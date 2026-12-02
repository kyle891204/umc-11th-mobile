import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/models/create_member_request.dart';
import '../../view_models/learning_member_session.dart';
import '../../view_models/sign_up_view_model.dart';
import '../../view_models/submit_status.dart';
import '../../widgets/common_app_bar.dart';
import '../../widgets/movielog_button.dart';
import '../../widgets/movielog_text_form_field.dart';
import 'sign_up_validators.dart';
import 'widgets/duplicate_check_field.dart';
import 'widgets/sign_up_header.dart';
import 'widgets/terms_agreement.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  /// 이 너비 이상이면 넓은 화면으로 보고 Form을 가운데 정렬합니다.
  static const double wideBreakpoint = 700;
  static const double formMaxWidth = 560;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nicknameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  bool _agreedToTerms = false;

  @override
  void dispose() {
    _nicknameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  bool _canSubmit(SignUpViewModel viewModel) =>
      SignUpValidators.nickname(_nicknameController.text) == null &&
      SignUpValidators.email(_emailController.text) == null &&
      SignUpValidators.password(_passwordController.text) == null &&
      _agreedToTerms &&
      viewModel.isChecked &&
      !viewModel.isSubmitting;

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;
    FocusScope.of(context).unfocus();
    final viewModel = context.read<SignUpViewModel>();
    await viewModel.submit(
      CreateMemberRequest(
        email: _emailController.text,
        password: _passwordController.text,
        nickname: _nicknameController.text,
      ),
    );
    if (!mounted) return;
    final memberId = viewModel.createdMemberId;
    if (viewModel.submitStatus == SubmitStatus.success && memberId != null) {
      // v7 로그인 응답에는 memberId가 없으므로 가입 결과의 memberId를 공개 평점 조회용으로 보관합니다.
      context.read<LearningMemberSession>().setMember(
        id: memberId,
        email: _emailController.text.trim(),
        nickname: viewModel.createdNickname,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${viewModel.createdNickname}님, 가입을 완료했어요. 로그인해 주세요.'),
        ),
      );
      // 가입 후 뒤로 가기로 회원가입 화면에 돌아오지 않도록 go로 이동합니다.
      context.go('/login');
      return;
    }
    final message = viewModel.snackbarMessage;
    if (message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SignUpViewModel>();

    // 제출 중에는 뒤로 가기·스와이프로 화면을 벗어날 수 없습니다.
    return PopScope(
      canPop: !viewModel.isSubmitting,
      child: Scaffold(
        appBar: const CommonAppBar(title: '회원가입'),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide =
                  constraints.maxWidth >= SignUpScreen.wideBreakpoint;
              return Align(
                alignment: isWide ? Alignment.center : Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isWide
                        ? SignUpScreen.formMaxWidth
                        : double.infinity,
                  ),
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SignUpHeader(),
                          const SizedBox(height: 32),
                          DuplicateCheckField(
                            controller: _nicknameController,
                            state: viewModel.nickname,
                            label: '닉네임',
                            hint: '두 글자 이상 입력',
                            prefixIcon: Icons.person_outline,
                            availableMessage: '사용할 수 있는 닉네임입니다.',
                            validator: SignUpValidators.nickname,
                            onChanged: (value) {
                              viewModel.onNicknameChanged(value);
                              setState(() {});
                            },
                            onCheck: () => viewModel.checkNickname(
                              _nicknameController.text,
                            ),
                            onFieldSubmitted: (_) =>
                                _emailFocusNode.requestFocus(),
                          ),
                          const SizedBox(height: 16),
                          DuplicateCheckField(
                            controller: _emailController,
                            state: viewModel.email,
                            focusNode: _emailFocusNode,
                            label: '이메일',
                            hint: 'movielog@example.com',
                            prefixIcon: Icons.mail_outline,
                            keyboardType: TextInputType.emailAddress,
                            availableMessage: '사용할 수 있는 이메일입니다.',
                            validator: SignUpValidators.email,
                            onChanged: (value) {
                              viewModel.onEmailChanged(value);
                              setState(() {});
                            },
                            onCheck: () =>
                                viewModel.checkEmail(_emailController.text),
                            onFieldSubmitted: (_) =>
                                _passwordFocusNode.requestFocus(),
                          ),
                          const SizedBox(height: 16),
                          MovieLogTextFormField(
                            controller: _passwordController,
                            focusNode: _passwordFocusNode,
                            label: '비밀번호',
                            hint: '8자 이상 입력',
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            validator: SignUpValidators.password,
                            errorText: viewModel.passwordErrorText,
                            enabled: !viewModel.isSubmitting,
                            onChanged: (_) {
                              viewModel.onPasswordChanged();
                              setState(() {});
                            },
                            onFieldSubmitted: (_) =>
                                FocusScope.of(context).unfocus(),
                          ),
                          const SizedBox(height: 16),
                          TermsAgreement(
                            value: _agreedToTerms,
                            onChanged: (value) =>
                                setState(() => _agreedToTerms = value),
                          ),
                          const SizedBox(height: 24),
                          // Form 하단 버튼은 전체 너비를 사용합니다.
                          MovieLogButton(
                            label: '가입하기',
                            width: double.infinity,
                            height: 56,
                            isLoading: viewModel.isSubmitting,
                            onPressed: _canSubmit(viewModel) ? _submit : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
