import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/mock_movies.dart';
import '../../widgets/movie_card.dart';
import 'widgets/home_hero_banner.dart';
import 'widgets/home_section_title.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final featured = movies.first;
    final popular = movies.skip(1).toList();

    return Scaffold(
      appBar: AppBar(
        title: Image.asset('assets/logos/movielog_logo.png', height: 28),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HomeHeroBanner(
            movie: featured,
            onTap: () => context.push('/movies/${featured.id}'),
          ),
          const SizedBox(height: 24),
          HomeSectionTitle(
            title: '지금 인기 있는 영화',
            onMore: () => context.go('/movies'),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 230,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: popular.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final movie = popular[index];
                return MovieCard(
                  movie: movie,
                  width: 130,
                  onTap: () => context.push('/movies/${movie.id}'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
