import numpy as np
from sklearn.metrics.pairwise import cosine_similarity

# Genre Space (TMDB)
GENRES = [
    "Action", "Adventure", "Animation", "Comedy", "Crime", "Documentary",
    "Drama", "Family", "Fantasy", "History", "Horror", "Music", "Mystery",
    "Romance", "Sci-Fi", "TV Movie", "Thriller", "War", "Western"
]

GENRE_INDEX = {genre: idx for idx, genre in enumerate(GENRES)}


# Encoding
def encode_genres(genres):
    vector = np.zeros(len(GENRES))
    for genre in genres:
        if genre in GENRE_INDEX:
            vector[GENRE_INDEX[genre]] = 1
    return vector


# KNN Recommendation

def recommend_movies_knn(movies, user_ratings, top_n=10):
    """
    movies: [{ id: str, genres: List[str] }]
    user_ratings: { movie_id: rating }
    """

    user_profile = np.zeros(len(GENRES))

    # Build user preference vector
    for movie in movies:
        mid = movie["id"]
        if mid in user_ratings:
            user_profile += encode_genres(movie["genres"]) * user_ratings[mid]

    if np.linalg.norm(user_profile) == 0:
        return []

    movie_vectors = []
    movie_ids = []

    for movie in movies:
        mid = movie["id"]
        if mid not in user_ratings:
            movie_vectors.append(encode_genres(movie["genres"]))
            movie_ids.append(mid)

    if not movie_vectors:
        return []

    similarities = cosine_similarity(
        user_profile.reshape(1, -1),
        np.array(movie_vectors)
    ).flatten()

    ranked = sorted(
        zip(movie_ids, similarities),
        key=lambda x: x[1],
        reverse=True
    )[:top_n]

    return [
        {"movie_id": mid, "score": round(float(score), 3)}
        for mid, score in ranked
    ]
