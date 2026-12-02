import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/models/favorite_list_item.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/favorites_view_model.dart';
import '../../view_models/load_phase.dart';
import '../../widgets/movielog_button.dart';
import '../../widgets/tmdb_poster_image.dart';
import '../movie_list/widgets/movie_list_states.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FavoritesViewModel>().refresh();
    });
  }

  /// 상세에서 즐겨찾기를 해제하고 돌아오면 목록을 다시 조회합니다.
  Future<void> _openMovie(FavoriteListItem item) async {
    final viewModel = context.read<FavoritesViewModel>();
    await context.push('/movies/${item.favorite.movieId}');
    if (!mounted) return;
    await viewModel.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('내 즐겨찾기'), centerTitle: true),
      body: Consumer<FavoritesViewModel>(
        builder: (context, vm, _) {
          return switch (vm.phase) {
            LoadPhase.idle || LoadPhase.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LoadPhase.empty => RefreshIndicator(
              onRefresh: vm.refresh,
              child: const MovieListEmpty(message: '아직 즐겨찾기한 영화가 없습니다.'),
            ),
            LoadPhase.error => MovieListError(
              message: vm.errorMessage,
              onRetry: vm.refresh,
            ),
            LoadPhase.ready => RefreshIndicator(
              onRefresh: vm.refresh,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: vm.items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = vm.items[index];
                  final movie = item.movie;
                  if (movie == null) {
                    // 이 영화 한 건의 정보만 실패했습니다. 다른 카드는 그대로 둡니다.
                    return ListTile(
                      leading: const SizedBox(
                        width: 48,
                        child: Icon(Icons.broken_image_outlined),
                      ),
                      title: Text('영화 #${item.favorite.movieId}'),
                      subtitle: Text(item.errorMessage ?? '정보가 없습니다.'),
                      trailing: MovieLogButton(
                        width: 100,
                        height: 36,
                        label: '정보 재조회',
                        onPressed: vm.refresh,
                      ),
                    );
                  }
                  return ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: TmdbPosterImage(
                        posterPath: movie.posterPath,
                        width: 48,
                        height: 72,
                        size: 'w185',
                      ),
                    ),
                    title: Text(movie.title, style: AppTextStyles.titleSmall),
                    subtitle: Text(
                      [
                        ?movie.releaseYear,
                        if (movie.genres.isNotEmpty) movie.genres.first.name,
                      ].join(' · '),
                      style: AppTextStyles.bodySmall,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openMovie(item),
                  );
                },
              ),
            ),
          };
        },
      ),
    );
  }
}
