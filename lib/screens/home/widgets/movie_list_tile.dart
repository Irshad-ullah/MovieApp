import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../models/movie.dart';
import '../../../widgets/movie_poster.dart';
import '../../../widgets/star_rating.dart';

/// One row of the main movie list: poster, text and quick rating stars.
class MovieListTile extends StatelessWidget {
  const MovieListTile({
    super.key,
    required this.movie,
    required this.rating,
    required this.onTap,
    required this.onRate,
  });

  final Movie movie;
  final int rating;
  final VoidCallback onTap;
  final ValueChanged<int> onRate;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(10),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            MoviePoster(url: movie.imageUrl, width: 100, height: 150),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    movie.genres.join(', '),
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    movie.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  StarRating(rating: rating, onRate: onRate, size: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
