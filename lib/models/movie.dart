import '../core/config.dart';

/// TMDB genre id -> display name.
const Map<int, String> tmdbGenres = {
  28: 'Action',
  12: 'Adventure',
  16: 'Animation',
  35: 'Comedy',
  80: 'Crime',
  99: 'Documentary',
  18: 'Drama',
  10751: 'Family',
  14: 'Fantasy',
  36: 'History',
  27: 'Horror',
  10402: 'Music',
  9648: 'Mystery',
  10749: 'Romance',
  878: 'Sci-Fi',
  10770: 'TV Movie',
  53: 'Thriller',
  10752: 'War',
  37: 'Western',
};

/// A movie as shown in the app. All fields are non-null, so the UI
/// never has to deal with missing TMDB data.
class Movie {
  final String id;
  final String title;
  final String description;

  /// Full poster URL (portrait), or an empty string when TMDB has no poster.
  final String imageUrl;

  /// Full backdrop URL (landscape 16:9), or an empty string if none.
  final String backdropUrl;
  final List<int> genreIds;
  final List<String> genres;
  final double popularity;

  const Movie({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    this.backdropUrl = '',
    required this.genreIds,
    required this.genres,
    required this.popularity,
  });

  bool get hasImage => imageUrl.isNotEmpty;

  /// Builds a [Movie] from one item of a TMDB list response.
  factory Movie.fromTmdb(Map<String, dynamic> json) {
    final genreIds = [
      for (final id in (json['genre_ids'] as List? ?? const []))
        if (id is int) id,
    ];
    String imageUrl(Object? path, String size) =>
        (path is String && path.isNotEmpty)
        ? '${AppConfig.tmdbImageRoot}/$size$path'
        : '';

    return Movie(
      id: json['id'].toString(),
      title: (json['title'] as String?) ?? 'Untitled',
      description: (json['overview'] as String?) ?? '',
      imageUrl: imageUrl(json['poster_path'], 'w500'),
      backdropUrl: imageUrl(json['backdrop_path'], 'w1280'),
      genreIds: genreIds,
      genres: [for (final id in genreIds) tmdbGenres[id] ?? 'Unknown'],
      popularity: (json['popularity'] as num?)?.toDouble() ?? 0,
    );
  }
}
