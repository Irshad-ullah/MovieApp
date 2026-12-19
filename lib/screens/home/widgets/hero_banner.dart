import 'dart:math';
import 'package:flutter/material.dart';
import '../../../models/movie.dart';
import '../../../widgets/movie_poster.dart';

/// Netflix-style featured movie: sharp full-width artwork that fades into
/// the black page, with title, genres and Play / More Info buttons.
class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.movie,
    required this.onPlay,
    required this.onInfo,
  });

  final Movie movie;
  final VoidCallback onPlay;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    // Wide screens (web, tablets) get the landscape backdrop; phones get
    // the portrait poster, like Netflix's mobile app.
    final wide = screen.width > 700 && movie.backdropUrl.isNotEmpty;
    final imageUrl = wide ? movie.backdropUrl : movie.imageUrl;
    final height = wide
        ? min(screen.width * 9 / 16, screen.height * 0.8)
        : min(screen.width * 1.5, screen.height * 0.75);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: onInfo,
            child: MoviePoster(url: imageUrl, fit: BoxFit.cover),
          ),
          // Darken the top so the app bar stays readable, and fade the
          // bottom into the black page.
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x99000000),
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0xCC000000),
                    Colors.black,
                  ],
                  stops: [0.0, 0.2, 0.5, 0.85, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 20,
            child: Column(
              children: [
                Text(
                  movie.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(blurRadius: 10, color: Colors.black)],
                  ),
                ),
                if (movie.genres.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    movie.genres.join('  •  '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: onPlay,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: onInfo,
                      icon: const Icon(Icons.info_outline),
                      label: const Text('More Info'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0x99606060),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
