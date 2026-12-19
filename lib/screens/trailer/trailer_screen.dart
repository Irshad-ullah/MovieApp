import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../../models/movie.dart';
import '../../services/tmdb_service.dart';

/// Looks up [movie]'s trailer and plays it in [TrailerScreen], or shows a
/// message if there is none.
Future<void> openTrailer(BuildContext context, Movie movie) async {
  // Grab these before the await so no BuildContext is used afterwards.
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  try {
    final videoId = await TmdbService.fetchTrailerVideoId(movie.id);
    if (videoId == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Trailer not available')),
      );
      return;
    }
    await navigator.push(
      MaterialPageRoute(
        builder: (_) => TrailerScreen(videoId: videoId, title: movie.title),
      ),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Error loading trailer: $e')),
    );
  }
}

/// Plays a YouTube trailer inside the app.
class TrailerScreen extends StatefulWidget {
  const TrailerScreen({super.key, required this.videoId, required this.title});

  final String videoId;
  final String title;

  @override
  State<TrailerScreen> createState() => _TrailerScreenState();
}

class _TrailerScreenState extends State<TrailerScreen> {
  late final YoutubePlayerController _controller =
      YoutubePlayerController.fromVideoId(
        videoId: widget.videoId,
        autoPlay: true,
        params: const YoutubePlayerParams(
          showFullscreenButton: true,
          strictRelatedVideos: true,
        ),
      );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  Future<void> _openInYouTube() async {
    await launchUrl(
      Uri.parse('https://www.youtube.com/watch?v=${widget.videoId}'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          '${widget.title} · Trailer',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              YoutubePlayer(controller: _controller),
              const SizedBox(height: 16),
              // Some studios block playback outside youtube.com.
              YoutubeValueBuilder(
                controller: _controller,
                buildWhen: (previous, current) =>
                    previous.error != current.error,
                builder: (context, value) => value.hasError
                    ? const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                        child: Text(
                          "This trailer can't be played inside the app.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              TextButton.icon(
                onPressed: _openInYouTube,
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open in YouTube'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
