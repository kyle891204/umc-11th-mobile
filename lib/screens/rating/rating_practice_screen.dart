import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/common_app_bar.dart';

/// 2주차 미니 실습: 별점 입력 상태를 로컬 State로 관리합니다.
class RatingPracticeScreen extends StatefulWidget {
  const RatingPracticeScreen({super.key});

  @override
  State<RatingPracticeScreen> createState() => _RatingPracticeScreenState();
}

class _RatingPracticeScreenState extends State<RatingPracticeScreen> {
  double _rating = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CommonAppBar(title: '평점 남기기'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Text('이 영화는 어떠셨나요?', style: AppTextStyles.titleMedium),
              const SizedBox(height: 24),
              RatingBar.builder(
                initialRating: _rating,
                minRating: 0.5,
                allowHalfRating: true,
                itemSize: 40,
                itemPadding: const EdgeInsets.symmetric(horizontal: 2),
                itemBuilder: (context, _) =>
                    const Icon(Icons.star_rounded, color: Colors.amber),
                onRatingUpdate: (value) => setState(() => _rating = value),
              ),
              const SizedBox(height: 12),
              Text(
                _rating == 0 ? '별점을 선택해주세요' : '${_rating.toStringAsFixed(1)}점',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.violet,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _rating == 0
                      ? null
                      : () => ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${_rating.toStringAsFixed(1)}점을 저장했어요.',
                            ),
                          ),
                        ),
                  child: const Text('평점 저장'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
