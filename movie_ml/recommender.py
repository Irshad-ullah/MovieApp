"""Content-based movie recommender.

Builds a "taste profile" over TMDB genre ids from the user's ratings and
ranks candidate movies by cosine similarity to that profile.
"""

from typing import Dict, List

import numpy as np

# Ratings are centred on this value: 1-2 stars count *against* a movie's
# genres, 3-5 stars count *for* them (5 stars strongest).
NEUTRAL_RATING = 2.5


def recommend_movies(
    candidates: List[Dict],
    user_ratings: Dict[str, int],
    rated_genres: Dict[str, List[int]],
    top_n: int = 10,
) -> List[Dict]:
    """
    candidates:   [{"id": str, "genre_ids": [int], "popularity": float}]
    user_ratings: {movie_id: 1..5}
    rated_genres: {movie_id: [genre_id]} for the rated movies
    Returns [{"movie_id": str, "score": float}], best first, never
    including movies the user already rated. Equal scores are ordered by
    popularity. Returns [] if the ratings carry no preference.
    """
    genre_ids = sorted(
        {g for genres in rated_genres.values() for g in genres}
        | {g for c in candidates for g in c["genre_ids"]}
    )
    if not genre_ids:
        return []
    index = {g: i for i, g in enumerate(genre_ids)}

    def encode(genres: List[int]) -> np.ndarray:
        vector = np.zeros(len(index))
        for g in genres:
            vector[index[g]] = 1.0
        return vector

    profile = np.zeros(len(index))
    for movie_id, rating in user_ratings.items():
        genres = rated_genres.get(movie_id)
        if genres:
            profile += encode(genres) * (rating - NEUTRAL_RATING)

    profile_norm = np.linalg.norm(profile)
    if profile_norm == 0:
        return []

    scored = []
    for movie in candidates:
        if movie["id"] in user_ratings:
            continue
        vector = encode(movie["genre_ids"])
        norm = np.linalg.norm(vector)
        score = float(vector @ profile / (norm * profile_norm)) if norm else 0.0
        scored.append((score, movie.get("popularity", 0.0), movie["id"]))

    scored.sort(key=lambda t: (t[0], t[1]), reverse=True)
    return [
        {"movie_id": movie_id, "score": round(score, 3)}
        for score, _, movie_id in scored[:top_n]
    ]
