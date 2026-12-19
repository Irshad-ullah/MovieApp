import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/movie.dart';
import 'movie_poster.dart';

/// The poster shown sharp in the centre over a blurred copy of itself.
/// Used for the home banner and the details screen header.
class BlurredPosterHeader extends StatelessWidget {
  const BlurredPosterHeader({
    super.key,
    required this.movie,
    required this.height,
    required this.posterHeight,
    this.blur = 15,
    this.showTitle = false,
  });

  final Movie movie;
  final double height;
  final double posterHeight;
  final double blur;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: MoviePoster(url: movie.imageUrl)),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: Container(color: Colors.black.withValues(alpha: 0.4)),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: MoviePoster(
              url: movie.imageUrl,
              height: posterHeight,
              width: posterHeight * 2 / 3, // TMDB posters are 2:3
              fit: BoxFit.contain,
            ),
          ),
          if (showTitle)
            Positioned(
              bottom: 0,
              left: 20,
              right: 20,
              child: Text(
                movie.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      blurRadius: 8,
                      color: Colors.black,
                      offset: Offset(2, 2),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
