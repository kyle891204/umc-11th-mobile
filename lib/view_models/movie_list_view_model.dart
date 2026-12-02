import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/models/tmdb_genre_dto.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/tmdb_movie_service.dart';
import '../preferences/genre_preference.dart';
import 'load_status.dart';

class MovieListViewModel extends ChangeNotifier {
  MovieListViewModel(this._service, {this.genrePreference});

  static const maxMovies = 30;

  final TmdbMovieService _service;
  final GenrePreference? genrePreference;

  List<TmdbMovieDto> movies = const [];
  List<TmdbGenreDto> genres = const [];

  /// null이면 "전체"
  int? selectedGenreId;
  LoadStatus status = LoadStatus.idle;
  String? message;

  /// 새로고침 실패처럼 기존 목록을 유지한 채 알려야 하는 오류
  String? refreshError;

  int _requestVersion = 0;
  bool _disposed = false;

  bool get isLoading => status == LoadStatus.loading;

  /// TMDB id를 key로 중복을 제거하며 최대 30개를 모읍니다.
  /// 페이지 크기를 하드코딩하지 않고 30개가 되거나 다음 페이지가 없을 때까지 요청합니다.
  Future<List<TmdbMovieDto>> fetchUpToThirtyMovies({int? genreId}) async {
    final byId = <int, TmdbMovieDto>{};
    var pageNumber = 1;
    var hasNextPage = true;
    while (byId.length < maxMovies && hasNextPage) {
      final page = await _service.discoverMovies(
        page: pageNumber,
        genreId: genreId,
      );
      for (final movie in page.results) {
        byId[movie.id] = movie;
        if (byId.length == maxMovies) break;
      }
      hasNextPage = pageNumber < page.totalPages && page.results.isNotEmpty;
      pageNumber++;
    }
    return byId.values.take(maxMovies).toList();
  }

  Future<void> loadInitial() async {
    final version = ++_requestVersion;
    status = LoadStatus.loading;
    message = null;
    notifyListeners();
    try {
      final saved = await genrePreference?.readGenreId();
      genres = await _service.fetchGenres();
      // 저장된 장르가 현재 장르 목록에 없으면 "전체"로 시작합니다.
      selectedGenreId = genres.any((genre) => genre.id == saved) ? saved : null;
      final discovered = await fetchUpToThirtyMovies(genreId: selectedGenreId);
      if (_isStale(version)) return;
      movies = discovered;
      status = movies.isEmpty ? LoadStatus.empty : LoadStatus.success;
    } on DioException {
      if (_isStale(version)) return;
      status = LoadStatus.error;
      message = '영화를 불러오지 못했어요. 다시 시도해 주세요.';
    }
    if (!_isStale(version)) notifyListeners();
  }

  /// 장르가 바뀌면 page 1부터 with_genres로 다시 요청합니다. 요청 중에는 장르를 바꿀 수 없습니다.
  Future<void> selectGenre(int? genreId) async {
    if (isLoading || genreId == selectedGenreId) return;
    selectedGenreId = genreId;
    await genrePreference?.saveGenreId(genreId);
    await _reload(showLoading: true);
  }

  /// Pull to Refresh: 기존 목록을 지우지 않고 유지하다가 성공하면 교체합니다.
  Future<void> refresh() => _reload(showLoading: movies.isEmpty);

  /// 실패 Dialog의 재시도: 마지막으로 선택한 장르로 page 1부터 다시 요청합니다.
  Future<void> retry() =>
      genres.isEmpty ? loadInitial() : _reload(showLoading: movies.isEmpty);

  void clearRefreshError() {
    refreshError = null;
  }

  Future<void> _reload({required bool showLoading}) async {
    final version = ++_requestVersion;
    refreshError = null;
    if (showLoading) {
      status = LoadStatus.loading;
      message = null;
      notifyListeners();
    }
    try {
      final result = await fetchUpToThirtyMovies(genreId: selectedGenreId);
      if (_isStale(version)) return;
      movies = result;
      status = result.isEmpty ? LoadStatus.empty : LoadStatus.success;
    } on DioException {
      if (_isStale(version)) return;
      if (movies.isNotEmpty && !showLoading) {
        // 최근 성공한 목록은 유지하고 Dialog로 알립니다.
        refreshError = '영화 목록을 새로 불러오지 못했어요.';
      } else {
        status = LoadStatus.error;
        message = '해당 장르 영화를 불러오지 못했어요.';
      }
    }
    if (!_isStale(version)) notifyListeners();
  }

  bool _isStale(int version) => _disposed || version != _requestVersion;

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }
}
