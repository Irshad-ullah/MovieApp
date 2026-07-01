# Movie Recommendation App (movieap)

A modern, full-stack Flutter movie application integrated with a Python-based FastAPI Machine Learning recommendation engine and Firebase.

---

## 🚀 Key Features

*   **Firebase Authentication**: Secure user registration and login flows.
*   **Real-time Database**: Synchronization of user ratings and profile settings in real-time using Firebase Realtime Database.
*   **TMDB Integration**: Seamlessly retrieves live popular movie details, descriptions, ratings, genres, and cast listings from The Movie Database (TMDB).
*   **In-App YouTube Trailer Player**: Play trailers directly inside the application using `youtube_player_flutter`.
*   **Machine Learning Recommendations**: Personalized content recommendations computed by a FastAPI backend using a K-Nearest Neighbors (KNN) & Cosine Similarity recommendation algorithm.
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
*   [main.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/main.dart): App initializer and Firebase setup.
*   **Screens** (`/lib/screens`):
    *   [wrapper.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/screens/wrapper.dart): Observes authentication state to direct user to Login/Signup or Home Screen.
    *   [login_screen.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/screens/login_screen.dart) & [signup_screen.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/screens/signup_screen.dart): Secure credentials handling.
    *   [home_screen.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/screens/home_screen.dart): Displays trending categories, custom genre filtering, search functionality, and personalized recommendation lists.
    *   [details_screen.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/screens/details_screen.dart): Displays detailed movie reviews, metadata, cast details, and allows rating (1-5 stars).
    *   [trailer_player_screen.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/screens/trailer_player_screen.dart): Embeds YouTube player for movie trailers.
*   **Services** (`/lib/services`):
    *   [movies_service.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/services/movies_service.dart): TMDB wrapper for details, cast, and popular feeds.
    *   [api_movie_service.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/services/api_movie_service.dart): Communication interface with the Python recommendation backend.
    *   [trailer_service.dart](file:///c:/Users/Irshadullah/FlutterDev/movieap/lib/services/trailer_service.dart): Resolves YouTube keys from TMDB.

### 🧠 Machine Learning Service (`/movie_ml`)
*   [app.py](file:///c:/Users/Irshadullah/FlutterDev/movieap/movie_ml/app.py): FastAPI server exposing `/recommend` POST endpoint.
*   [recommendMovie.py](file:///c:/Users/Irshadullah/FlutterDev/movieap/movie_ml/recommendMovie.py): Builds a user genre preference vector based on history and user rating weights. Computes Cosine Similarity between user preferences and the TMDB candidates.

---

## 🛠️ Installation & Setup

### 1. Prerequisites
*   [Flutter SDK](https://docs.flutter.dev/get-started/install) (v3.10.1 or higher recommended)
*   [Python](https://www.python.org/downloads/) (v3.8 or higher)
*   A Firebase Project with Authentication & Realtime Database enabled

### 2. Setting Up the ML Recommendation Service
Open a terminal in the `./movie_ml` directory:

```bash
# Navigate to movie_ml directory
cd movie_ml

# Create Python virtual environment
python -m venv venv

# Activate virtual environment
# On Windows (PowerShell):
.\venv\Scripts\Activate.ps1
# On macOS/Linux:
source venv/bin/activate

# Install required dependencies
pip install fastapi uvicorn requests scikit-learn numpy pydantic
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

#### Run the Application:
```bash
flutter run
```

---

## ⚙️ Configuration Notes
*   **Android Emulator Loopback**: If running on the Android Emulator, change `mlApiUrl` in `api_movie_service.dart` to use `http://10.0.2.2:8000/recommend` instead of `localhost`.
*   **TMDB API Key**: The current API key in `app.py` is configured for demonstration. Update with your own API key in production.

