import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../preferences/login_preference.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/auth_view_model.dart';
import '../../widgets/movielog_button.dart';
import '../../widgets/movielog_text_form_field.dart';

/// 로그인 화면은 AuthViewModel.login()만 호출합니다. 이동은 Router가 인증 상태를 보고 결정합니다.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final AuthViewModel _auth;
  late final LoginPreference _loginPreference;
  bool _rememberEmail = false;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthViewModel>();
    _loginPreference = context.read<LoginPreference>();
    _auth.addListener(_showSessionExpired);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSessionExpired());
    _restoreEmail();
  }

  Future<void> _restoreEmail() async {
    final saved = await _loginPreference.readSavedEmail();
    if (!mounted || saved == null) return;
    setState(() {
      _email.text = saved;
      _rememberEmail = true;
    });
  }

  /// 만료로 로그아웃됐을 때만 안내합니다. 직접 로그아웃·로그인 실패에서는 표시하지 않습니다.
  void _showSessionExpired() {
    if (!mounted || !_auth.sessionExpired) return;
    _auth.consumeSessionExpired();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('로그인이 만료됐어요. 다시 로그인해 주세요.')));
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await _loginPreference.saveEmail(_rememberEmail ? _email.text : null);
    await _auth.login(_email.text.trim(), _password.text);
  }

  @override
  void dispose() {
    _auth.removeListener(_showSessionExpired);
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final loading = auth.status == AuthStatus.authenticating;
    final enabled = !loading && !auth.storageCleanupInProgress;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('로그인'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 32),
                    SvgPicture.asset(
                      'assets/logos/movielog_logo.svg',
                      width: 72,
                      height: 72,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'MovieLog에 로그인',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleLarge,
                    ),
                    const SizedBox(height: 40),
                    MovieLogTextFormField(
                      controller: _email,
                      enabled: enabled,
                      label: '이메일',
                      prefixIcon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? '이메일을 입력해 주세요.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    MovieLogTextFormField(
                      controller: _password,
                      enabled: enabled,
                      label: '비밀번호',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      validator: (value) =>
                          (value?.isEmpty ?? true) ? '비밀번호를 입력해 주세요.' : null,
                      onFieldSubmitted: (_) => enabled ? _submit() : null,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _rememberEmail,
                      title: const Text('이메일 저장'),
                      onChanged: enabled
                          ? (value) =>
                                setState(() => _rememberEmail = value ?? false)
                          : null,
                    ),
                    if (auth.message != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          auth.message!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 32),
                    MovieLogButton(
                      label: '로그인',
                      width: double.infinity,
                      height: 52,
                      isLoading: loading,
                      onPressed: enabled ? _submit : null,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: enabled
                          ? () => context.push('/register')
                          : null,
                      child: const Text('아직 계정이 없나요? 회원가입'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
