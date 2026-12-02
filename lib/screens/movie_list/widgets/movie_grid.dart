import 'package:flutter/material.dart';

import '../../../models/movie.dart';
import '../../../widgets/movie_card.dart';
import 'movie_list_tile.dart';

class MovieGrid extends StatelessWidget {
  const MovieGrid({
    super.key,
    required this.movies,
    required this.onTap,
    this.isGrid = true,
  });

  final List<Movie> movies;
  final ValueChanged<Movie> onTap;
  final bool isGrid;

  @override
  Widget build(BuildContext context) {
    if (!isGrid) {
      return ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: movies.length,
        separatorBuilder: (_, _) => const Divider(height: 24),
        itemBuilder: (context, index) => MovieListTile(
          movie: movies[index],
          onTap: () => onTap(movies[index]),
        ),
      );
    }
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 12,
        childAspectRatio: 0.55,
      ),
      itemCount: movies.length,
      itemBuilder: (context, index) =>
          MovieCard(movie: movies[index], onTap: () => onTap(movies[index])),
    );
  }
}
