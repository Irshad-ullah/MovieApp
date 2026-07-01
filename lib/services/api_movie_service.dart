import 'dart:convert';
import 'package:http/http.dart' as http;
// import 'movies_service.dart'; // your existing TMDB service

class ApiMovieService {
  static const String mlApiUrl = String.fromEnvironment(
    'ML_API_URL',
    defaultValue: 'http://127.0.0.1:8000/recommend',
  );


  /// Fetch recommended movies based on user ratings
  /// `userRatings` -> map of movie_id -> rating
  /// `allMovies` -> full list from MovieService.fetchPopularMovies()
  static Future<List<Map<String, dynamic>>> fetchRecommendedMovies(
    Map<String, int> userRatings,
    List<Map<String, dynamic>> allMovies,
  ) async {
    try {
      final body = json.encode({"user_ratings": userRatings});

      final response = await http.post(
        Uri.parse(mlApiUrl),
        headers: {"Content-Type": "application/json"},
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final recommendations = data['recommendations'] as List;

        // Map recommended movie IDs to full movie details
        final List<Map<String, dynamic>> mapped = [];
        for (var rec in recommendations) {
          final movie = allMovies.firstWhere(
            (m) => m['id'] == rec['movie_id'],
            orElse: () => {},
          );
          if (movie.isNotEmpty) {
            movie['score'] = (rec['score'] as num).toDouble();
            mapped.add(movie);
          }
        }

        return mapped;
      } else {
        throw Exception(
          "Failed to fetch recommended movies from ML API (Status: ${response.statusCode})",
        );
      }
    } catch (e) {
      throw Exception("Error fetching recommended movies: $e");
    }
  }
}
