import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../../../data/models/tmdb_movie_detail_dto.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/favorite_button.dart';
import '../../../widgets/tmdb_poster_image.dart';

class MovieDetailHeader extends StatelessWidget {
  const MovieDetailHeader({super.key, required this.movie});

  final TmdbMovieDetailDto movie;

  @override
  Widget build(BuildContext context) {
    final meta = [
      ?movie.releaseYear,
      if (movie.genres.isNotEmpty)
        movie.genres.map((genre) => genre.name).join(', '),
      if (movie.runtime != null && movie.runtime! > 0) '${movie.runtime}분',
    ].join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: TmdbPosterImage(
            posterPath: movie.posterPath,
            width: 120,
            height: 176,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(movie.title, style: AppTextStyles.titleLarge),
                  ),
                  const FavoriteButton(),
                ],
              ),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(meta, style: AppTextStyles.bodySmall),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  RatingBarIndicator(
                    rating: movie.starRating,
                    itemSize: 20,
                    itemBuilder: (_, _) =>
                        const Icon(Icons.star_rounded, color: Colors.amber),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    movie.starRating.toStringAsFixed(1),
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
