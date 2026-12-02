import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 회원가입·로그인 등에서 공통으로 쓰는 입력창.
class MovieLogTextFormField extends StatefulWidget {
  const MovieLogTextFormField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.isPassword = false,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.suffix,
    this.enabled = true,
    this.errorText,
    this.isVerified = false,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool isPassword;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final Widget? suffix;
  final bool enabled;

  /// 서버 검증 결과처럼 validator 밖에서 정해지는 오류 문구
  final String? errorText;

  /// 서버 확인을 통과하면 입력창 안쪽에 체크 아이콘을 표시합니다.
  final bool isVerified;

  @override
  State<MovieLogTextFormField> createState() => _MovieLogTextFormFieldState();
}

class _MovieLogTextFormFieldState extends State<MovieLogTextFormField> {
  bool _obscure = true;

  OutlineInputBorder _border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      obscureText: widget.isPassword && _obscure,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        prefixIcon: widget.prefixIcon == null ? null : Icon(widget.prefixIcon),
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: _obscure ? '비밀번호 보기' : '비밀번호 숨기기',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : widget.isVerified
            ? const Icon(Icons.check_circle, color: Colors.green)
            : widget.suffix,
        errorText: widget.errorText,
        filled: true,
        fillColor: AppColors.white,
        enabledBorder: _border(AppColors.gray.withValues(alpha: 0.4)),
        focusedBorder: _border(AppColors.violet, 2),
        errorBorder: _border(errorColor),
        focusedErrorBorder: _border(errorColor, 2),
        disabledBorder: _border(AppColors.gray.withValues(alpha: 0.2)),
      ),
    );
  }
}
