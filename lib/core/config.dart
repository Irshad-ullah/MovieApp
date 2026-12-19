import 'package:flutter/foundation.dart';

/// Central place for all runtime configuration.
///
/// Values come from `--dart-define-from-file=.env.json` (see README).
class AppConfig {
  AppConfig._();

  static const String tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');
  static const String tmdbBaseUrl = String.fromEnvironment(
    'TMDB_BASE_URL',
    defaultValue: 'https://api.themoviedb.org/3',
  );
  /// Image URLs are `$tmdbImageRoot/<size>/<path>`, e.g. size w500 or w1280.
  static const String tmdbImageRoot = 'https://image.tmdb.org/t/p';

  static const Duration httpTimeout = Duration(seconds: 15);

  static const String _mlApiUrlOverride = String.fromEnvironment('ML_API_URL');

  /// URL of the FastAPI `/recommend` endpoint.
  ///
  /// If `ML_API_URL` is not set, picks a sensible local default:
  /// the Android emulator reaches the host PC via 10.0.2.2, everything
  /// else (web, desktop, iOS simulator) via 127.0.0.1.
  /// On a physical phone, set `ML_API_URL` to your PC's LAN IP.
  static String get mlApiUrl {
    if (_mlApiUrlOverride.isNotEmpty) return _mlApiUrlOverride;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/recommend';
    }
    return 'http://127.0.0.1:8000/recommend';
  }

  /// Throws a clear error when the app was started without its secrets.
  static void ensureTmdbConfigured() {
    if (tmdbApiKey.isEmpty) {
      throw StateError(
        'TMDB_API_KEY is not set. Run the app with '
        '`flutter run --dart-define-from-file=.env.json`.',
      );
    }
  }
}
