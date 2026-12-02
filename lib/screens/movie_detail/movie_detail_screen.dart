import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/tmdb_movie_detail_dto.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/load_status.dart';
import '../../view_models/movie_detail_view_model.dart';
import '../../widgets/rating_dialog.dart';
import '../movie_list/widgets/movie_list_states.dart';
import 'widgets/movie_detail_header.dart';

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  // TODO(7~8주차): 즐겨찾기·평점은 자체 API와 연결합니다. 지금은 화면 내부 상태로만 관리합니다.
  bool _isFavorite = false;
  double? _myRating;

  void _toggleFavorite() {
    setState(() => _isFavorite = !_isFavorite);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(_isFavorite ? '즐겨찾기에 추가했어요.' : '즐겨찾기에서 삭제했어요.'),
        ),
      );
  }

  Future<void> _openRatingDialog(TmdbMovieDetailDto movie) async {
    final rating = await showDialog<double>(
      context: context,
      builder: (_) =>
          RatingDialog(movieTitle: movie.title, initialRating: _myRating ?? 0),
    );
    if (rating == null || !mounted) return;
    setState(() => _myRating = rating);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${rating.toStringAsFixed(1)}점을 남겼어요.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MovieDetailViewModel>();
    final movie = viewModel.movie;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (movie != null)
            IconButton(
              tooltip: '즐겨찾기',
              icon: Icon(_isFavorite ? Icons.bookmark : Icons.bookmark_border),
              onPressed: _toggleFavorite,
            ),
        ],
      ),
      body: switch (viewModel.status) {
        LoadStatus.idle ||
        LoadStatus.loading => const Center(child: CircularProgressIndicator()),
        LoadStatus.empty => const MovieListEmpty(message: '영화를 찾을 수 없어요.'),
        LoadStatus.error => MovieListError(
          message: '영화 정보를 불러오지 못했어요.',
          onRetry: viewModel.load,
        ),
        LoadStatus.success => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            MovieDetailHeader(movie: movie!),
            const SizedBox(height: 24),
            const Text('줄거리', style: AppTextStyles.titleMedium),
            const SizedBox(height: 8),
            if (movie.overview.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('줄거리 정보가 없어요.', style: AppTextStyles.bodySmall),
                ),
              )
            else
              Text(movie.overview, style: AppTextStyles.bodyMedium),
            const SizedBox(height: 24),
            if (_myRating != null) ...[
              Text(
                '내 평점 ${_myRating!.toStringAsFixed(1)}점',
                style: AppTextStyles.titleSmall,
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () => _openRatingDialog(movie),
                icon: const Icon(Icons.star_rounded),
                label: Text(_myRating == null ? '평점 남기기' : '평점 수정하기'),
              ),
            ),
          ],
        ),
      },
    );
  }
}
