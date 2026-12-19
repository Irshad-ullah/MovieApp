import 'package:flutter/material.dart';

/// A network poster that shows a placeholder when the movie has no
/// poster or the image fails to load (instead of throwing).
class MoviePoster extends StatelessWidget {
  const MoviePoster({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _placeholder();
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  Widget _placeholder() => Container(
    width: width,
    height: height,
    color: Colors.grey[850],
    alignment: Alignment.center,
    child: const Icon(Icons.movie, color: Colors.white54, size: 40),
  );
}
