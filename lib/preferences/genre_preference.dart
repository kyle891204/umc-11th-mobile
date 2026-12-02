import 'package:shared_preferences/shared_preferences.dart';

/// 마지막으로 선택한 장르처럼 민감하지 않은 설정값만 저장합니다.
/// 토큰·비밀번호 같은 값은 flutter_secure_storage를 사용합니다.
class GenrePreference {
  GenrePreference({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  /// 5주차부터 장르 이름 대신 TMDB 장르 ID를 저장합니다. 값이 없으면 "전체"입니다.
  static const _selectedGenreKey = 'selected_genre';

  final SharedPreferencesAsync _preferences;

  Future<int?> readGenreId() async {
    final value = await _preferences.getString(_selectedGenreKey);
    return int.tryParse(value ?? '');
  }

  Future<void> saveGenreId(int? genreId) async {
    if (genreId == null) {
      await _preferences.remove(_selectedGenreKey);
    } else {
      await _preferences.setString(_selectedGenreKey, '$genreId');
    }
  }
}
