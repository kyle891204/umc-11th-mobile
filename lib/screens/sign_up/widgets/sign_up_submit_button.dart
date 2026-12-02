import 'package:flutter/material.dart';

class SignUpSubmitButton extends StatelessWidget {
  const SignUpSubmitButton({super.key, required this.onPressed});

  /// null이면 버튼이 비활성화됩니다.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(onPressed: onPressed, child: const Text('가입하기')),
    );
  }
}
