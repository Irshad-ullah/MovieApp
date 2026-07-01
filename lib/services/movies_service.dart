import 'dart:convert';
import 'package:http/http.dart' as http;

class MovieService {
  static const String apiKey = String.fromEnvironment(
    'TMDB_API_KEY',
    defaultValue: '8d17564edace0f27dbb35f4ff6d4857b',
  );
  static const String baseUrl = String.fromEnvironment(
    'TMDB_BASE_URL',
    defaultValue: 'https://api.themoviedb.org/3',
  );


  // TMDB genre mapping
  static const Map<int, String> genreMap = {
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
  };

  /// Common mapper
  static Map<String, dynamic> _mapMovie(dynamic movie) {
    List<int> genreIds = List<int>.from(movie['genre_ids'] ?? []);
    List<String> genreNames = genreIds
        .map((id) => genreMap[id] ?? "Unknown")
        .toList();

    return {
      "id": movie['id'].toString(),
      "title": movie['title'],
      "image": movie['poster_path'] != null
          ? "https://image.tmdb.org/t/p/w500${movie['poster_path']}"
          : "",
      "genreIds": genreIds,
      "genres": genreNames,
      "popularity": movie['popularity'],
      "description": movie['overview'],
    };
  }

  //main dataset

  static Future<List<Map<String, dynamic>>> fetchPopularMovies({
    int pages = 10,
  }) async {
    List<Map<String, dynamic>> allMovies = [];

    for (int page = 1; page <= pages; page++) {
      final url = Uri.parse(
        '$baseUrl/movie/popular?api_key=$apiKey&language=en-US&page=$page',
      );

      final response = await http.get(url);
      if (response.statusCode != 200) {
        throw Exception("Failed to fetch movies");
      }

      final data = json.decode(response.body);
      final results = data['results'] as List;

      allMovies.addAll(results.map(_mapMovie));
    }

    return allMovies;
  }

  //  Trending movies

  static Future<List<Map<String, dynamic>>> fetchTrendingMovies() async {
    final url = Uri.parse('$baseUrl/trending/movie/week?api_key=$apiKey');

    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception("Failed to fetch trending movies");
    }

    final data = json.decode(response.body);
    final results = data['results'] as List;

    return results.map(_mapMovie).toList();
  }
}
