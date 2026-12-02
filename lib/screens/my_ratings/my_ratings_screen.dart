import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/models/rating_dto.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/load_status.dart';
import '../../view_models/my_ratings_view_model.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/movielog_button.dart';
import '../../widgets/rating_dialog.dart';
import '../movie_list/widgets/movie_list_states.dart';
import 'widgets/delete_rating_dialog.dart';
import 'widgets/rating_card.dart';

class MyRatingsScreen extends StatelessWidget {
  const MyRatingsScreen({super.key});

  Future<void> _onEditPressed(BuildContext context, RatingDto rating) async {
    final viewModel = context.read<MyRatingsViewModel>();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RatingDialog(
        title: '평점 수정',
        initialScore: rating.score,
        initialComment: rating.comment, // null이면 빈 칸으로 시작합니다.
        onSubmit: (score, comment) => viewModel.updateRating(
          ratingId: rating.ratingId,
          score: score,
          comment: comment,
        ),
      ),
    );
    if (!context.mounted || saved != true) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('평점을 수정했어요.')));
  }

  Future<void> _onDeletePressed(BuildContext context, RatingDto rating) async {
    final viewModel = context.read<MyRatingsViewModel>();
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteRatingDialog(
        onConfirm: () => viewModel.deleteRating(rating.ratingId),
      ),
    );
    if (!context.mounted || deleted != true) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('평점을 삭제했어요.')));
  }

  /// 다중 삭제는 확인 Dialog를 먼저 닫고, 삭제 중에는 화면 위 오버레이로 이탈을 막습니다.
  Future<void> _onDeleteSelectedPressed(BuildContext context) async {
    final viewModel = context.read<MyRatingsViewModel>();
    final count = viewModel.selectedRatingIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('선택한 평점 $count개를 삭제할까요?'),
        content: const Text('삭제한 평점은 복구할 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final failed = await viewModel.deleteSelectedRatings();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failed == 0
              ? '선택한 평점을 삭제했어요.'
              : '$failed개 항목을 삭제하지 못했습니다. 선택된 항목을 다시 확인해 주세요.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MyRatingsViewModel>();
    final canEdit = viewModel.status == LoadStatus.success;

    return PopScope(
      canPop: !viewModel.isDeletingSelected,
      child: LoadingOverlay(
        isLoading: viewModel.isDeletingSelected,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('내가 등록한 평점'),
            centerTitle: true,
            actions: [
              if (canEdit)
                TextButton(
                  onPressed: viewModel.isEditing
                      ? viewModel.cancelEditing
                      : viewModel.startEditing,
                  child: Text(viewModel.isEditing ? '취소' : '편집'),
                ),
            ],
          ),
          bottomNavigationBar: viewModel.isEditing
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: MovieLogButton(
                      label: '선택한 ${viewModel.selectedRatingIds.length}개 삭제',
                      width: double.infinity,
                      height: 52,
                      onPressed: viewModel.selectedRatingIds.isEmpty
                          ? null
                          : () => _onDeleteSelectedPressed(context),
                    ),
                  ),
                )
              : null,
          body: switch (viewModel.status) {
            LoadStatus.idle || LoadStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LoadStatus.error => MovieListError(
              message: viewModel.refreshWarning ?? viewModel.message,
              onRetry: viewModel.load,
            ),
            LoadStatus.empty => RefreshIndicator(
              onRefresh: viewModel.load,
              child: MovieListEmpty(
                message: viewModel.isSessionOnly
                    ? '이번 로그인에서 등록한 평점이 없어요.\n영화 상세에서 평점을 남기면 여기서 수정·삭제할 수 있어요.'
                    : '아직 등록한 평점이 없어요.',
              ),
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
                      viewModel.isEditing
                          ? '${viewModel.selectedRatingIds.length}개 선택됨'
                          : viewModel.message ??
                                '평점 ${viewModel.ratings.length}개',
                      style: AppTextStyles.bodySmall,
                    );
                  }
                  final entry = viewModel.ratings[index - 1];
                  final rating = entry.rating;
                  return RatingCard(
                    entry: entry,
                    isSelecting: viewModel.isEditing,
                    isSelected: viewModel.selectedRatingIds.contains(
                      rating.ratingId,
                    ),
                    onSelectedChanged: (_) =>
                        viewModel.toggleSelected(rating.ratingId),
                    onTap: entry.movie == null
                        ? null
                        : () => context.push('/movies/${rating.movieId}'),
                    onEdit: () => _onEditPressed(context, rating),
                    onDelete: () => _onDeletePressed(context, rating),
                  );
                },
              ),
            ),
          },
        ),
      ),
    );
  }
}
