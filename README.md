# Movie Recommendation App (movieap)

A modern, full-stack Flutter movie application integrated with a Python-based FastAPI Machine Learning recommendation engine and Firebase.

---

## 🚀 Key Features

*   **Firebase Authentication**: Secure user registration and login flows.
*   **Real-time Database**: Synchronization of user ratings and profile settings in real-time using Firebase Realtime Database.
*   **TMDB Integration**: Seamlessly retrieves live popular movie details, descriptions and genres from The Movie Database (TMDB).
*   **In-App Trailers**: Plays the movie's YouTube trailer inside the app (`youtube_player_iframe`), with an "Open in YouTube" fallback.
*   **Infinite Movie List**: Loads more popular movies from TMDB as you scroll.
*   **Machine Learning Recommendations**: Personalized content recommendations computed by a FastAPI backend using a content-based (genre) cosine similarity recommender.
*   **Modern Dark UI Theme**: A sleek, dark user interface designed for visual comfort and high-quality styling.

---

## 🏗️ Project Architecture

```mermaid
graph TD
    A[Flutter App Frontend] -->|1. Authenticate| B(Firebase Auth)
    A -->|2. Save/Retrieve Ratings| C(Firebase Realtime DB)
    A -->|3. Fetch Movie Meta & Trailers| D(TMDB API)
    A -->|4. Request Recommendations| E[FastAPI Recommendation Service]
    E -->|Fetch Candidate Pool| D
    E -->|Compute Cosine Similarity| E
```

### 📱 Flutter Frontend (`/lib`)
*   `main.dart`: App initializer and Firebase setup.
*   `core/config.dart`: All runtime configuration (TMDB key, URLs, ML API address, timeouts).
*   `models/movie.dart`: The `Movie` model and TMDB genre map; parses TMDB JSON null-safely.
*   **Services** (`/lib/services`): talk to external APIs.
    *   `tmdb_service.dart`: Popular movies and trailer lookup from TMDB.
    *   `recommendation_service.dart`: Client for the Python recommendation server.
*   **Repositories** (`/lib/repositories`): read and write Firebase Realtime Database.
    *   `rating_repository.dart`: The user's movie ratings (`ratings/{uid}/{movieId}`).
    *   `user_repository.dart`: User profiles (`users/{uid}`).
*   `core/theme.dart` & `core/validators.dart`: App colours/theme and shared form validators.
*   **Screens** (`/lib/screens`), one folder per feature, each with its own `widgets/`:
    *   `wrapper.dart`: Shows Login or Home depending on auth state.
    *   `auth/`: `login_screen.dart`, `signup_screen.dart` (shared `AuthLayout` and `AuthTextField`).
    *   `home/`: `home_screen.dart` with Netflix-style featured movie (Play / More Info), infinite scroll, recommendations row, genre filter, search and quick-rate list.
    *   `details/`: `details_screen.dart` with rating and trailer button.
    *   `trailer/`: `trailer_screen.dart`, the in-app YouTube player.
*   **Shared widgets** (`/lib/widgets`): `movie_poster.dart` (poster with placeholder), `star_rating.dart`, `blurred_poster_header.dart`.

### 🧠 Machine Learning Service (`/movie_ml`)
*   [app.py](file:///c:/Users/Irshadullah/FlutterDev/movieap/movie_ml/app.py): FastAPI server exposing `/recommend` POST endpoint.
*   `recommender.py`: Builds a taste profile over TMDB genre ids from the user's ratings (centred on 2.5, so 1–2★ count against a genre and 3–5★ for it) and ranks the app's candidate movies by cosine similarity, ties broken by popularity. Rated movies the app didn't send are looked up on TMDB.

---

## 🛠️ Installation & Setup

### 1. Prerequisites
*   [Flutter SDK](https://docs.flutter.dev/get-started/install) (v3.10.1 or higher recommended)
*   [Python](https://www.python.org/downloads/) (v3.8 or higher)
*   A Firebase Project with Authentication & Realtime Database enabled

### 2. Setting Up the ML Recommendation Service
Run **only the block for your OS** (one-time setup; skip `python -m venv venv` if the `venv` folder already exists):

**Windows (PowerShell):**
```powershell
cd movie_ml
python -m venv venv
.\venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env   # then put your TMDB key in .env
```

**macOS / Linux:**
```bash
cd movie_ml
python3 -m venv venv
source venv/bin/activate
python -m pip install -r requirements.txt
cp .env.example .env          # then put your TMDB key in .env
```

Run the FastAPI backend server:
```bash
uvicorn app:app --reload --host 127.0.0.1 --port 8000
```
*   The interactive API docs will be available at `http://127.0.0.1:8000/docs`.

### 3. Setting Up the Flutter Frontend
Open a terminal in the root directory:

```bash
# Fetch Flutter packages
flutter pub get
```

Create `.env.json` in the project root from `.env.example.json` and fill in your TMDB key and Firebase values.

For Android builds, download `google-services.json` from the Firebase console (Project settings → Your apps → Android app) and place it at `android/app/google-services.json`. It is git-ignored because it contains API keys.

Publish the database rules from `database.rules.json` (Firebase console → Realtime Database → Rules, or `firebase deploy --only database`).

#### Run the Application:
```bash
flutter run --dart-define-from-file=.env.json
```

---

## ⚙️ Configuration Notes
*   **Secrets**: `.env.json` (Flutter) and `movie_ml/.env` (Python) are git-ignored. Never commit real keys.
*   **ML API URL**: Detected automatically: `http://10.0.2.2:8000/recommend` on the Android emulator, `http://127.0.0.1:8000/recommend` elsewhere. On a physical phone, add `"ML_API_URL": "http://<your-PC-LAN-IP>:8000/recommend"` to `.env.json`, add that IP to `android/app/src/main/res/xml/network_security_config.xml`, and start uvicorn with `--host 0.0.0.0`.
*   **Health check**: `GET http://127.0.0.1:8000/health` should return `{"status": "ok"}`.
