import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../theme/app_text_styles.dart';
import '../../view_models/load_status.dart';
import '../../view_models/my_ratings_view_model.dart';
import '../movie_list/widgets/movie_list_states.dart';
import 'widgets/rating_card.dart';

/// 6주차: 로그인 사용자가 아닌 학습용 memberId 1의 공개 평점을 조회합니다.
class MyRatingsScreen extends StatelessWidget {
  const MyRatingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('내가 등록한 평점'), centerTitle: true),
      body: Consumer<MyRatingsViewModel>(
        builder: (context, viewModel, child) {
          return switch (viewModel.status) {
            LoadStatus.idle || LoadStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LoadStatus.error => MovieListError(
              message: viewModel.message,
              onRetry: viewModel.load,
            ),
            LoadStatus.empty => RefreshIndicator(
              onRefresh: viewModel.load,
              child: const MovieListEmpty(message: '아직 등록한 평점이 없어요.'),
            ),
            LoadStatus.success => RefreshIndicator(
              onRefresh: viewModel.load,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: viewModel.ratings.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Text(
                      viewModel.message ??
                          '학습용 회원(memberId ${viewModel.memberId})의 평점 ${viewModel.ratings.length}개',
                      style: AppTextStyles.bodySmall,
                    );
                  }
                  final entry = viewModel.ratings[index - 1];
                  return RatingCard(
                    entry: entry,
                    onTap: entry.movie == null
                        ? null
                        : () => context.push('/movies/${entry.rating.movieId}'),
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
