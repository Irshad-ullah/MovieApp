import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config.dart';
import '../models/movie.dart';

/// Client for the FastAPI recommendation server in `movie_ml/`.
class RecommendationService {
  RecommendationService._();

  /// Sends the user's ratings and the movies the app has loaded, and
  /// returns the recommended ones from [candidates], best match first.
  static Future<List<Movie>> fetchRecommendations(
    Map<String, int> userRatings,
    List<Movie> candidates,
  ) async {
    final response = await http
        .post(
          Uri.parse(AppConfig.mlApiUrl),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'user_ratings': userRatings,
            'candidates': [
              for (final m in candidates)
                {
                  'id': m.id,
                  'genre_ids': m.genreIds,
                  'popularity': m.popularity,
                },
            ],
          }),
        )
        .timeout(AppConfig.httpTimeout);

    if (response.statusCode != 200) {
      throw Exception('ML API returned ${response.statusCode}');
    }

    final byId = {for (final m in candidates) m.id: m};
    final recommendations =
        json.decode(response.body)['recommendations'] as List? ?? const [];
    return [
      for (final rec in recommendations)
        if (byId[rec['movie_id']] case final movie?) movie,
    ];
  }
}
