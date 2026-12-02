import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../view_models/load_status.dart';
import '../../view_models/movie_home_view_model.dart';
import '../../widgets/movie_card.dart';
import '../movie_list/widgets/movie_list_states.dart';
import 'widgets/home_hero_banner.dart';
import 'widgets/home_section_title.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MovieHomeViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: Image.asset('assets/logos/movielog_logo.png', height: 28),
      ),
      body: switch (viewModel.status) {
        LoadStatus.idle ||
        LoadStatus.loading => const Center(child: CircularProgressIndicator()),
        LoadStatus.error => MovieListError(
          message: viewModel.message,
          onRetry: viewModel.loadPopular,
        ),
        LoadStatus.empty => const MovieListEmpty(message: '인기 영화가 없어요.'),
        LoadStatus.success => _HomeContent(viewModel: viewModel),
      },
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.viewModel});

  final MovieHomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final popular = viewModel.popularMovies;
    final featured = popular.first;

    return RefreshIndicator(
      onRefresh: viewModel.loadPopular,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HomeHeroBanner(
            movie: featured,
            onTap: () => context.push('/movies/${featured.id}'),
          ),
          const SizedBox(height: 24),
          HomeSectionTitle(
            title: '인기 영화 TOP 5',
            onMore: () => context.go('/movies'),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 250,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: popular.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final movie = popular[index];
                return MovieCard(
                  movie: movie,
                  width: 140,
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
