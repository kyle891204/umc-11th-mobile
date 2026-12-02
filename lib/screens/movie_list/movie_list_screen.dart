import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../view_models/load_status.dart';
import '../../view_models/movie_list_view_model.dart';
import 'widgets/genre_chip_bar.dart';
import 'widgets/movie_grid.dart';
import 'widgets/movie_list_states.dart';

class MovieListScreen extends StatefulWidget {
  const MovieListScreen({super.key});

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  late final MovieListViewModel _viewModel = context.read<MovieListViewModel>();
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_showRetryDialogIfNeeded);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_showRetryDialogIfNeeded);
    super.dispose();
  }

  /// 새로고침이 실패해도 기존 목록은 유지하고 재시도 Dialog만 띄웁니다.
  Future<void> _showRetryDialogIfNeeded() async {
    final error = _viewModel.refreshError;
    if (error == null || _isDialogOpen || !mounted) return;
    _viewModel.clearRefreshError();
    _isDialogOpen = true;
    final retry = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.wifi_off_rounded),
        title: const Text('요청에 실패했어요'),
        content: Text('$error\n네트워크 상태를 확인한 뒤 다시 시도해주세요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('재시도'),
          ),
        ],
      ),
    );
    _isDialogOpen = false;
    if (retry == true) await _viewModel.retry();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('영화')),
      body: Consumer<MovieListViewModel>(
        builder: (context, viewModel, child) {
          final content = switch (viewModel.status) {
            LoadStatus.idle || LoadStatus.loading => const MovieListLoading(),
            LoadStatus.error => MovieListError(
              message: viewModel.message,
              onRetry: viewModel.loadInitial,
            ),
            LoadStatus.empty => const MovieListEmpty(
              message: '해당 장르의 영화가 없어요.',
            ),
            LoadStatus.success => MovieGrid(
              movies: viewModel.movies,
              // 배열 index가 아니라 TMDB id를 Path Parameter로 전달합니다.
              onTap: (movie) => context.push('/movies/${movie.id}'),
            ),
          };

          return Column(
            children: [
              if (viewModel.genres.isNotEmpty)
                GenreChipBar(
                  genres: viewModel.genres,
                  selectedGenreId: viewModel.selectedGenreId,
                  enabled: !viewModel.isLoading,
                  onSelected: viewModel.selectGenre,
                ),
              Expanded(
                // Loading 중에는 Pull to Refresh가 동작하지 않도록 RefreshIndicator를 붙이지 않습니다.
                child: viewModel.isLoading
                    ? content
                    : RefreshIndicator(
                        onRefresh: viewModel.refresh,
                        child: content,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
