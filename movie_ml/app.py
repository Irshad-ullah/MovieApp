
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Dict, List
import os
import requests
from recommendMovie import recommend_movies_knn

# Load environment variables from .env file
try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

# Configuration
TMDB_API_KEY = os.getenv("TMDB_API_KEY", "8d17564edace0f27dbb35f4ff6d4857b")
TMDB_POPULAR_URL = os.getenv("TMDB_POPULAR_URL", "https://api.themoviedb.org/3/movie/popular")



GENRES = {
    28: "Action",
    12: "Adventure",
    16: "Animation",
    35: "Comedy",
    80: "Crime",
    99: "Documentary",
    18: "Drama",
    10751: "Family",
    14: "Fantasy",
    36: "History",
    27: "Horror",
    10402: "Music",
    9648: "Mystery",
    10749: "Romance",
    878: "Sci-Fi",
    10770: "TV Movie",
    53: "Thriller",
    10752: "War",
    37: "Western",
}

app = FastAPI(title="Movie Recommendation ML API")


# Enable CORS

origins = [
    "http://localhost",
    "http://localhost:3000",
    "http://127.0.0.1",
    "http://127.0.0.1:3000",
    "http://10.0.2.2:3000",  # Android emulator localhost
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # you can restrict to your Flutter app URL
    allow_credentials=True,
    allow_methods=["*"],  # GET, POST, OPTIONS...
    allow_headers=["*"],
)


# Request & Response Models

class RecommendationRequest(BaseModel):
    user_ratings: Dict[str, int] 


class RecommendedMovie(BaseModel):
    movie_id: str
    score: float


class RecommendationResponse(BaseModel):
    recommendations: List[RecommendedMovie]



# Helper: Fetch TMDB movies

def fetch_tmdb_movies(pages: int = 2) -> List[Dict]:
    movies = []
    for page in range(1, pages + 1):
        response = requests.get(
            TMDB_POPULAR_URL,
            params={"api_key": TMDB_API_KEY, "language": "en-US", "page": page},
        )
        if response.status_code != 200:
            raise HTTPException(status_code=500, detail="Failed to fetch movies from TMDB")
        data = response.json()
        for m in data.get("results", []):
            movies.append(
                {
                    "id": str(m["id"]),
                    "title": m.get("title", ""),
                    "genres": [GENRES.get(g, "Unknown") for g in m.get("genre_ids", [])],
                    "poster_path": m.get("poster_path"),
                    "overview": m.get("overview", ""),
                    "popularity": m.get("popularity", 0),
                }
            )
    return movies



# Recommendation Endpoint

@app.post("/recommend", response_model=RecommendationResponse)
def recommend(request: RecommendationRequest):
    # Fetch latest movies from TMDB
    movies = fetch_tmdb_movies(pages=2)

    # If user has not rated any movie, return top popular movies
    if not request.user_ratings:
        recommendations = [{"movie_id": m["id"], "score": 0.0} for m in movies[:10]]
        return {"recommendations": recommendations}

    # Get recommendations from ML module
    recommendations = recommend_movies_knn(movies, request.user_ratings, top_n=10)
    return {"recommendations": recommendations}
