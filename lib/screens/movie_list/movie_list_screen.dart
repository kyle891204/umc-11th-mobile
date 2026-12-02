import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../view_models/load_phase.dart';
import '../../view_models/movie_list_view_model.dart';
import '../../widgets/movie_card.dart';
import '../../widgets/movie_page_footer.dart';
import 'widgets/genre_chip_bar.dart';
import 'widgets/movie_list_states.dart';

/// 첫 page만 불러오고, 끝에 가까워지면 다음 page를 이어 붙입니다. (무한 스크롤 + 더 보기 버튼)
class MovieListScreen extends StatefulWidget {
  const MovieListScreen({super.key});

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  static const _loadMoreThreshold = 400.0;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < _loadMoreThreshold) {
      final viewModel = context.read<MovieListViewModel>();
      // 실패 후에는 자동으로 반복 요청하지 않고 재시도 버튼을 누르게 합니다.
      if (viewModel.loadMoreError == null) viewModel.loadNextPage();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MovieListViewModel>();

    final content = switch (viewModel.phase) {
      LoadPhase.idle || LoadPhase.loading => const MovieListLoading(),
      LoadPhase.error => MovieListError(
        message: viewModel.errorMessage,
        onRetry: viewModel.refresh,
      ),
      LoadPhase.empty => const MovieListEmpty(message: '해당 장르의 영화가 없어요.'),
      LoadPhase.ready => CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 12,
                childAspectRatio: 0.55,
              ),
              itemCount: viewModel.movies.length,
              itemBuilder: (context, index) {
                final movie = viewModel.movies[index];
                return MovieCard(
                  movie: movie,
                  onTap: () => context.push('/movies/${movie.id}'),
                );
              },
            ),
          ),
          SliverToBoxAdapter(child: MoviePageFooter(vm: viewModel)),
        ],
      ),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('영화'),
        actions: [
          IconButton(
            tooltip: '영화 검색',
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/movies/search'),
          ),
        ],
      ),
      body: Column(
        children: [
          if (viewModel.genres.isNotEmpty)
            GenreChipBar(
              genres: viewModel.genres,
              selectedGenreId: viewModel.selectedGenreId,
              onSelected: viewModel.selectGenre,
            ),
          Expanded(
            child: viewModel.phase == LoadPhase.loading
                ? content
                : RefreshIndicator(
                    onRefresh: viewModel.refresh,
                    child: content,
                  ),
          ),
        ],
      ),
    );
  }
}
