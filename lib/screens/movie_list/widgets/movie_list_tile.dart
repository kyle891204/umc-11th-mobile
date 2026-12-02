import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../../../models/movie.dart';
import '../../../theme/app_text_styles.dart';

class MovieListTile extends StatelessWidget {
  const MovieListTile({super.key, required this.movie, required this.onTap});

  final Movie movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              movie.posterAsset,
              width: 64,
              height: 92,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movie.title, style: AppTextStyles.titleSmall),
                const SizedBox(height: 4),
                Text(
                  '${movie.genre} · ${movie.year}',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 6),
                RatingBarIndicator(
                  rating: movie.averageRating,
                  itemSize: 16,
                  itemBuilder: (_, _) =>
                      const Icon(Icons.star_rounded, color: Colors.amber),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
