import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const String tmdbApiKey = "8d17564edace0f27dbb35f4ff6d4857b";
const String tmdbBaseUrl = "https://api.themoviedb.org/3";

class TrailerService {
  //Fetch the official YouTube trailer URL for a movie
  static Future<String?> fetchTrailerUrl(String movieId) async {
    final url = Uri.parse(
      "$tmdbBaseUrl/movie/$movieId/videos?api_key=$tmdbApiKey&language=en-US",
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final results = data['results'] as List;

      // Only official trailers
      final trailer = results.firstWhere(
        (video) =>
            video['site'] == 'YouTube' &&
            video['type'] == 'Trailer' &&
            video['official'] == true,
        orElse: () => null,
      );

      if (trailer != null) {
        return "https://www.youtube.com/watch?v=${trailer['key']}";
      }
    }
    return null;
  }

  /// Launch the trailer URL in YouTube app or browser
  static Future<void> launchTrailer(String url) async {
    final uri = Uri.parse(url);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw "Could not launch trailer URL: $url";
    }
  }
}
