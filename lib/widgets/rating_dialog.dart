import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';
import 'movie_rating_input.dart';

/// 별점을 고르는 커스텀 Dialog. 저장하면 선택한 별점을 pop의 결과로 돌려줍니다.
class RatingDialog extends StatefulWidget {
  const RatingDialog({
    super.key,
    required this.movieTitle,
    this.initialRating = 0,
  });

  final String movieTitle;
  final double initialRating;

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  late double _rating = widget.initialRating;

  /// RatingBar는 initialRating을 처음 한 번만 읽으므로 Key를 바꿔 다시 그립니다.
  int _resetCount = 0;

  void _reset() {
    setState(() {
      _rating = 0;
      _resetCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.movieTitle,
              style: AppTextStyles.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            const Text('이 영화에 별점을 남겨주세요', style: AppTextStyles.bodySmall),
            const SizedBox(height: 20),
            MovieRatingInput(
              key: ValueKey(_resetCount),
              rating: _rating,
              onChanged: (value) => setState(() => _rating = value),
            ),
            const SizedBox(height: 8),
            Text(_rating == 0 ? '선택 안 함' : '${_rating.toStringAsFixed(1)}점'),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: _rating == 0 ? null : _reset,
                  child: const Text('다시 선택'),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('취소'),
                ),
                FilledButton(
                  onPressed: _rating == 0
                      ? null
                      : () => Navigator.of(context).pop(_rating),
                  child: const Text('저장'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
