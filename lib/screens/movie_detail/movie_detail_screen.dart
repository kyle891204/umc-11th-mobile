import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../theme/app_text_styles.dart';
import '../../view_models/load_status.dart';
import '../../view_models/movie_detail_view_model.dart';
import '../../view_models/submit_status.dart';
import '../../widgets/rating_dialog.dart';
import '../movie_list/widgets/movie_list_states.dart';
import 'widgets/movie_detail_header.dart';

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  // TODO(9주차): 즐겨찾기는 v8 API와 연결합니다. 지금은 화면 내부 상태로만 관리합니다.
  bool _isFavorite = false;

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

  Future<void> _openRatingDialog() async {
    final viewModel = context.read<MovieDetailViewModel>();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // 저장 중 바깥 탭으로 닫히는 것도 막습니다.
      builder: (_) => RatingDialog(
        onSubmit: (score, comment) async {
          await viewModel.createRating(score: score, comment: comment);
          if (viewModel.submitStatus != SubmitStatus.success) {
            throw StateError(viewModel.submitMessage ?? '저장에 실패했습니다.');
          }
        },
      ),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('평점을 등록했습니다. 마이페이지의 "내가 등록한 평점"에서 확인할 수 있습니다.'),
      ),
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
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: viewModel.canRate ? _openRatingDialog : null,
                icon: const Icon(Icons.star_rounded),
                label: const Text('평점 남기기'),
              ),
            ),
            if (!viewModel.canRate) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/register'),
                  child: const Text('평점을 남기려면 학습용 회원가입이 필요해요'),
                ),
              ),
            ],
          ],
        ),
      },
    );
  }
}
