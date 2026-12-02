import 'package:shared_preferences/shared_preferences.dart';

enum MovieSort {
  latest('최신순'),
  rating('평점순'),
  title('제목순');

  const MovieSort(this.label);

  final String label;
}

/// 마지막 선택 장르·정렬처럼 민감하지 않은 설정값만 저장합니다.
/// 토큰·비밀번호 같은 값은 flutter_secure_storage를 사용합니다.
class GenrePreference {
  GenrePreference({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const allGenres = '전체';
  static const _selectedGenreKey = 'selected_genre';
  static const _sortKey = 'movie_sort';

  final SharedPreferencesAsync _preferences;

  Future<String> read() async =>
      await _preferences.getString(_selectedGenreKey) ?? allGenres;

  Future<void> save(String genre) =>
      _preferences.setString(_selectedGenreKey, genre);

  Future<void> clear() => _preferences.remove(_selectedGenreKey);

  Future<MovieSort> readSort() async {
    final name = await _preferences.getString(_sortKey);
    return MovieSort.values.firstWhere(
      (sort) => sort.name == name,
      orElse: () => MovieSort.latest,
    );
  }

  Future<void> saveSort(MovieSort sort) =>
      _preferences.setString(_sortKey, sort.name);
}
