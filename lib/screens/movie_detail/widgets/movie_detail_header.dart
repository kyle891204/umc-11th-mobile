import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../../../models/movie.dart';
import '../../../theme/app_text_styles.dart';

class MovieDetailHeader extends StatelessWidget {
  const MovieDetailHeader({super.key, required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            movie.posterAsset,
            width: 120,
            height: 176,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(movie.title, style: AppTextStyles.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${movie.genre} · ${movie.year}',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  RatingBarIndicator(
                    rating: movie.averageRating,
                    itemSize: 20,
                    itemBuilder: (_, _) =>
                        const Icon(Icons.star_rounded, color: Colors.amber),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    movie.averageRating.toStringAsFixed(1),
                    style: AppTextStyles.titleSmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
