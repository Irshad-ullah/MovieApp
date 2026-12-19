import os
import time
from concurrent.futures import ThreadPoolExecutor
from typing import Annotated, Dict, List, Optional

import requests
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from recommender import recommend_movies

# Configuration (from movie_ml/.env or the process environment)
load_dotenv()

TMDB_API_KEY = os.getenv("TMDB_API_KEY")
TMDB_BASE_URL = os.getenv("TMDB_BASE_URL", "https://api.themoviedb.org/3").rstrip("/")

if not TMDB_API_KEY:
    raise RuntimeError(
        "TMDB_API_KEY is not set. Add it to movie_ml/.env (see README)."
    )

POPULAR_PAGES = 5            # fallback pool when the client sends no candidates
CACHE_TTL_SECONDS = 10 * 60  # popular list changes slowly; avoid hitting TMDB per request
REQUEST_TIMEOUT_SECONDS = 10

app = FastAPI(title="Movie Recommendation ML API")

# The API uses no cookies/auth, so credentials stay off; "*" is then valid CORS.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Request & Response Models

Rating = Annotated[int, Field(ge=1, le=5)]


class Candidate(BaseModel):
    id: str
    genre_ids: List[int] = []
    popularity: float = 0.0


class RecommendationRequest(BaseModel):
    user_ratings: Dict[str, Rating]
    # Movies the client can show. Recommending from the client's own list
    # guarantees every returned id exists in the app. If omitted, the
    # server uses TMDB's popular list.
    candidates: Optional[List[Candidate]] = None
    top_n: int = Field(10, ge=1, le=50)


class RecommendedMovie(BaseModel):
    movie_id: str
    score: float


class RecommendationResponse(BaseModel):
    recommendations: List[RecommendedMovie]


# TMDB helpers

def _tmdb_get(path: str, **params) -> Dict:
    try:
        response = requests.get(
            f"{TMDB_BASE_URL}{path}",
            params={"api_key": TMDB_API_KEY, "language": "en-US", **params},
            timeout=REQUEST_TIMEOUT_SECONDS,
        )
    except requests.RequestException as e:
        raise HTTPException(status_code=502, detail=f"TMDB unreachable: {e}")
    if response.status_code != 200:
        raise HTTPException(
            status_code=502,
            detail=f"TMDB returned {response.status_code} for {path}",
        )
    return response.json()


_popular_cache: Dict[str, object] = {"movies": None, "fetched_at": 0.0}


def fetch_popular_pool(pages: int = POPULAR_PAGES) -> List[Dict]:
    """TMDB popular movies as candidates, cached for CACHE_TTL_SECONDS."""
    cached = _popular_cache["movies"]
    if cached and time.time() - _popular_cache["fetched_at"] < CACHE_TTL_SECONDS:
        return cached

    movies = []
    for page in range(1, pages + 1):
        for m in _tmdb_get("/movie/popular", page=page).get("results", []):
            movies.append(
                {
                    "id": str(m["id"]),
                    "genre_ids": m.get("genre_ids", []),
                    "popularity": m.get("popularity", 0.0),
                }
            )
    _popular_cache["movies"] = movies
    _popular_cache["fetched_at"] = time.time()
    return movies


# A movie's genres never change, so this cache needs no expiry.
_genre_cache: Dict[str, List[int]] = {}


def _fetch_movie_genre_ids(movie_id: str) -> Optional[List[int]]:
    try:
        details = _tmdb_get(f"/movie/{movie_id}")
    except HTTPException:
        return None  # skip this rating rather than fail the whole request
    return [g["id"] for g in details.get("genres", [])]


def resolve_rated_genres(
    rated_ids: List[str], known: Dict[str, List[int]]
) -> Dict[str, List[int]]:
    """Genre ids for every rated movie: from the candidates if present,
    otherwise looked up on TMDB (in parallel, cached)."""
    missing = [
        mid for mid in rated_ids if mid not in known and mid not in _genre_cache
    ]
    if missing:
        with ThreadPoolExecutor(max_workers=8) as pool:
            for mid, genres in zip(missing, pool.map(_fetch_movie_genre_ids, missing)):
                if genres is not None:
                    _genre_cache[mid] = genres

    resolved = {}
    for mid in rated_ids:
        genres = known.get(mid) or _genre_cache.get(mid)
        if genres:
            resolved[mid] = genres
    return resolved


def _dedupe(movies: List[Dict]) -> List[Dict]:
    seen, unique = set(), []
    for m in movies:
        if m["id"] not in seen:
            seen.add(m["id"])
            unique.append(m)
    return unique


# Endpoints

@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/recommend", response_model=RecommendationResponse)
def recommend(request: RecommendationRequest):
    if request.candidates is not None:
        pool = [c.model_dump() for c in request.candidates]
    else:
        pool = fetch_popular_pool()
    pool = _dedupe(pool)

    # No ratings yet: most popular movies
    if not request.user_ratings:
        popular = sorted(pool, key=lambda m: m["popularity"], reverse=True)
        return {
            "recommendations": [
                {"movie_id": m["id"], "score": 0.0} for m in popular[: request.top_n]
            ]
        }

    known = {m["id"]: m["genre_ids"] for m in pool}
    rated_genres = resolve_rated_genres(list(request.user_ratings), known)

    recommendations = recommend_movies(
        pool, request.user_ratings, rated_genres, top_n=request.top_n
    )
    return {"recommendations": recommendations}
