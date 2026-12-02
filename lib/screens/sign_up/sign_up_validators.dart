/// 회원가입 입력값 검증 규칙 (v6 CreateMemberDto 기준).
/// 클라이언트 검증은 빠른 안내용이며 서버 검증을 대체하지 않습니다.
abstract final class SignUpValidators {
  static final _emailRegExp = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  static final _passwordRegExp = RegExp(
    r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*]).{8,}$',
  );

  static String? nickname(String? value) {
    final nickname = value?.trim() ?? '';
    if (nickname.isEmpty) return '닉네임을 입력해주세요.';
    if (nickname.length < 2) return '닉네임은 두 글자 이상 입력해주세요.';
    if (nickname.length > 12) return '닉네임은 12자 이하로 입력해주세요.';
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return '이메일을 입력해주세요.';
    if (!_emailRegExp.hasMatch(email)) return '올바른 이메일 형식이 아닙니다.';
    return null;
  }

  static String? password(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return '비밀번호를 입력해주세요.';
    if (password.length < 8) return '비밀번호는 8자 이상 입력해주세요.';
    if (!_passwordRegExp.hasMatch(password)) {
      return '대문자·소문자·숫자·특수문자(!@#\$%^&*)를 모두 포함해주세요.';
    }
    return null;
  }
}
