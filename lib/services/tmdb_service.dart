import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config.dart';
import '../models/movie.dart';

/// One page of a TMDB list.
typedef MoviePage = ({List<Movie> movies, int totalPages});

/// All calls to The Movie Database (movies and trailers).
class TmdbService {
  TmdbService._();

  /// TMDB never serves list pages beyond 500.
  static const int maxPages = 500;

  /// One page (20 movies) of TMDB's popular list. Pages start at 1.
  static Future<MoviePage> fetchPopularPage(int page) async {
    final data = await _get('/movie/popular', {
      'language': 'en-US',
      'page': '$page',
    });
    final totalPages = (data['total_pages'] as num?)?.toInt() ?? page;
    return (
      movies: [
        for (final item in (data['results'] as List? ?? const []))
          Movie.fromTmdb(Map<String, dynamic>.from(item)),
      ],
      totalPages: totalPages < maxPages ? totalPages : maxPages,
    );
  }

  /// The first [pages] popular pages fetched in parallel, de-duplicated
  /// (TMDB pages can overlap while popularity shifts).
  static Future<MoviePage> fetchPopularPages(int pages) async {
    final results = await Future.wait([
      for (int page = 1; page <= pages; page++) fetchPopularPage(page),
    ]);
    final byId = <String, Movie>{};
    for (final result in results) {
      for (final movie in result.movies) {
        byId.putIfAbsent(movie.id, () => movie);
      }
    }
    return (movies: byId.values.toList(), totalPages: results.first.totalPages);
  }

  /// The YouTube video id of the movie's trailer, preferring official
  /// trailers, or `null` if the movie has none.
  static Future<String?> fetchTrailerVideoId(String movieId) async {
    final data = await _get('/movie/$movieId/videos', {'language': 'en-US'});
    final videos = (data['results'] as List? ?? const [])
        .where((v) => v['site'] == 'YouTube' && v['type'] == 'Trailer')
        .toList();
    if (videos.isEmpty) return null;

    final trailer = videos.firstWhere(
      (v) => v['official'] == true,
      orElse: () => videos.first,
    );
    return trailer['key'] as String?;
  }

  static Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> query,
  ) async {
    AppConfig.ensureTmdbConfigured();
    final url = Uri.parse(
      '${AppConfig.tmdbBaseUrl}$path',
    ).replace(queryParameters: {'api_key': AppConfig.tmdbApiKey, ...query});

    final response = await http.get(url).timeout(AppConfig.httpTimeout);
    if (response.statusCode != 200) {
      throw Exception('TMDB request $path failed (${response.statusCode})');
    }
    return json.decode(response.body) as Map<String, dynamic>;
  }
}
