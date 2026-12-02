import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';

class SignUpHeader extends StatelessWidget {
  const SignUpHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('MovieLog에\n오신 것을 환영해요', style: AppTextStyles.titleLarge),
        SizedBox(height: 8),
        Text('닉네임과 이메일로 간단하게 가입할 수 있어요.', style: AppTextStyles.bodySmall),
      ],
    );
  }
}
