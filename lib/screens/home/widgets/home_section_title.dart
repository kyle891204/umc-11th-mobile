import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';

class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle({super.key, required this.title, this.onMore});

  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTextStyles.titleMedium)),
        if (onMore != null)
          TextButton(onPressed: onMore, child: const Text('전체 보기')),
      ],
    );
  }
}
