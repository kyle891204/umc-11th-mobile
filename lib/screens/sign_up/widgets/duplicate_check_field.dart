import 'package:flutter/material.dart';

import '../../../view_models/sign_up_view_model.dart';
import '../../../widgets/movielog_button.dart';
import '../../../widgets/movielog_text_form_field.dart';

/// 입력창과 중복 확인 버튼을 Row의 형제로 두고 8px 간격을 줍니다.
class DuplicateCheckField extends StatelessWidget {
  const DuplicateCheckField({
    super.key,
    required this.controller,
    required this.state,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    required this.availableMessage,
    required this.validator,
    required this.onChanged,
    required this.onCheck,
    this.focusNode,
    this.keyboardType,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final DuplicateCheckState state;
  final String label;
  final String hint;
  final IconData prefixIcon;
  final String availableMessage;
  final FormFieldValidator<String> validator;
  final ValueChanged<String> onChanged;
  final VoidCallback onCheck;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final isAvailable = state.status == CheckStatus.available;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MovieLogTextFormField(
                controller: controller,
                focusNode: focusNode,
                label: label,
                hint: hint,
                prefixIcon: prefixIcon,
                keyboardType: keyboardType,
                textInputAction: TextInputAction.next,
                validator: validator,
                errorText: state.errorText,
                isVerified: isAvailable,
                onChanged: onChanged,
                onFieldSubmitted: onFieldSubmitted,
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              // 입력창 옆 보조 버튼이므로 width를 주지 않아 내용 기반 크기를 사용합니다.
              child: MovieLogButton(
                label: '중복 확인',
                isLoading: state.status == CheckStatus.checking,
                // 형식이 맞지 않으면 서버에 묻지 않습니다.
                onPressed: state.canCheck && validator(controller.text) == null
                    ? onCheck
                    : null,
              ),
            ),
          ],
        ),
        if (isAvailable)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4),
            child: Text(
              availableMessage,
              style: const TextStyle(fontSize: 12, color: Colors.green),
            ),
          ),
      ],
    );
  }
}
