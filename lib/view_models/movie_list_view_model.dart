import 'dart:async';

import '../data/models/tmdb_genre_dto.dart';
import '../preferences/genre_preference.dart';
import 'paged_movies_view_model.dart';

/// 영화 목록 화면: page 단위 Discover 목록 + 장르 Chip
class MovieListViewModel extends PagedMoviesViewModel {
  MovieListViewModel({required super.tmdbApi, this.genrePreference});

  final GenrePreference? genrePreference;

  List<TmdbGenreDto> genres = const [];

  int? get selectedGenreId => condition.genreId;

  /// 장르 목록과 저장된 장르를 먼저 읽고 첫 page를 불러옵니다.
  Future<void> start() async {
    int? saved;
    try {
      saved = await genrePreference?.readGenreId();
      genres = await tmdbApi.fetchGenres();
    } catch (_) {
      // 장르를 못 불러와도 전체 목록은 보여줍니다.
    }
    if (isDisposed) return;
    final genreId = genres.any((genre) => genre.id == saved) ? saved : null;
    await loadInitial(genreId: genreId);
  }

  /// 장르가 바뀌면 이전 목록을 비우고 첫 page부터 다시 불러옵니다.
  Future<void> selectGenre(int? genreId) async {
    if (genreId == selectedGenreId) return;
    unawaited(genrePreference?.saveGenreId(genreId));
    await loadInitial(genreId: genreId);
  }
}
