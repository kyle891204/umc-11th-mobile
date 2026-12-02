import 'package:shared_preferences/shared_preferences.dart';

/// Challenge: "이메일 저장". 이메일만 저장하며 비밀번호와 토큰은 절대 저장하지 않습니다.
class LoginPreference {
  LoginPreference({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _savedEmailKey = 'movielog.saved_email';

  final SharedPreferencesAsync _preferences;

  Future<String?> readSavedEmail() => _preferences.getString(_savedEmailKey);

  Future<void> saveEmail(String? email) async {
    if (email == null || email.trim().isEmpty) {
      await _preferences.remove(_savedEmailKey);
    } else {
      await _preferences.setString(_savedEmailKey, email.trim());
    }
  }
}
