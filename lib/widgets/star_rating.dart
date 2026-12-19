import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Five tappable stars. [rating] is 0 (unrated) to 5.
class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.rating,
    required this.onRate,
    this.size = 24,
  });

  final int rating;
  final ValueChanged<int> onRate;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return InkResponse(
          onTap: () => onRate(i + 1),
          radius: size * 0.8,
          child: Padding(
            padding: EdgeInsets.all(size * 0.12),
            child: Icon(
              i < rating ? Icons.star : Icons.star_border,
              color: AppColors.star,
              size: size,
            ),
          ),
        );
      }),
    );
  }
}
