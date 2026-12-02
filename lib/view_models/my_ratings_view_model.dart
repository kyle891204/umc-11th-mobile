import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/network/api_error.dart';
import '../data/models/rating_dto.dart';
import '../data/models/rating_request.dart';
import '../data/models/rating_with_movie.dart';
import '../data/models/tmdb_movie_detail_dto.dart';
import '../data/services/rating_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'auth_view_model.dart';
import 'load_status.dart';
import 'session_ratings_store.dart';

/// 내가 등록한 평점.
/// - 이번 실행에서 가입해 memberId를 아는 계정: 공개 GET /v8/members/{memberId}/ratings로 전체 목록
/// - 그 외: 이번 세션에서 등록한 평점(POST result)만 표시
/// 수정·삭제는 모두 토큰 기반 v7 API를 사용합니다.
class MyRatingsViewModel extends ChangeNotifier {
  MyRatingsViewModel(
    this._service,
    this._movieService,
    this._auth,
    this._sessionRatings, {
    required this.memberId,
  });

  final RatingApiService _service;
  final TmdbMovieService _movieService;
  final AuthViewModel _auth;
  final SessionRatingsStore _sessionRatings;
  final int? memberId;

  final Map<int, TmdbMovieDetailDto?> _movieCache = {};
  int _requestVersion = 0;
  bool _disposed = false;

  List<RatingWithMovie> ratings = const [];
  LoadStatus status = LoadStatus.idle;
  String? message;
  String? refreshWarning;

  bool isEditing = false;
  final Set<int> selectedRatingIds = {};
  bool isDeletingSelected = false;

  /// 공개 목록을 조회할 수 없어 이번 세션 기록만 보여주는 중인지
  bool get isSessionOnly => memberId == null;

  Future<void> load() async {
    final version = ++_requestVersion;
    status = LoadStatus.loading;
    message = null;
    notifyListeners();

    bool isStale() => _disposed || version != _requestVersion;

    try {
      final id = memberId;
      final rawRatings = id == null
          ? _sessionRatings.ratings
          : await _service.fetchMemberRatings(id);
      if (isStale()) return;
      final entries = await _attachMovies(rawRatings, isStale);
      if (entries == null) return;
      ratings = entries;
      status = entries.isEmpty ? LoadStatus.empty : LoadStatus.success;
      if (entries.any((entry) => entry.movie == null)) {
        message = '일부 영화 정보를 가져오지 못해 제목·포스터를 대신 표시합니다.';
      }
    } on DioException catch (error) {
      if (isStale()) return;
      status = LoadStatus.error;
      message = writeMyRatingsErrorMessage(error);
    }
    if (!isStale()) notifyListeners();
  }

  Future<List<RatingWithMovie>?> _attachMovies(
    List<RatingDto> rawRatings,
    bool Function() isStale,
  ) async {
    final entries = <RatingWithMovie>[];
    for (final rating in rawRatings) {
      if (isStale()) return null;
      if (!_movieCache.containsKey(rating.movieId)) {
        try {
          _movieCache[rating.movieId] = await _movieService.findMovieById(
            rating.movieId,
          );
        } on DioException {
          // 일시적인 실패는 캐시하지 않습니다.
        }
      }
      entries.add(
        RatingWithMovie(rating: rating, movie: _movieCache[rating.movieId]),
      );
    }
    return isStale() ? null : entries;
  }

  Future<void> _refreshAfterWrite() async {
    await load();
    if (_disposed) return;
    refreshWarning = status == LoadStatus.error
        ? '저장은 완료됐지만 목록을 불러오지 못했습니다. 조회만 다시 시도해 주세요.'
        : null;
    notifyListeners();
  }

  Future<void> updateRating({
    required int ratingId,
    required int score,
    String? comment,
  }) async {
    final version = _auth.sessionVersion;
    try {
      final updated = await _service.updateRating(
        ratingId: ratingId,
        request: UpdateRatingRequest(score: score, comment: comment),
      );
      if (version != _auth.sessionVersion) return;
      _sessionRatings.upsert(updated);
    } on DioException catch (error) {
      await _handleWriteError(error, version, ratingId);
      rethrow;
    }
    await _refreshAfterWrite();
  }

  Future<void> deleteRating(int ratingId) async {
    final version = _auth.sessionVersion;
    try {
      await _service.deleteRating(ratingId);
      if (version != _auth.sessionVersion) return;
      _sessionRatings.remove(ratingId);
    } on DioException catch (error) {
      await _handleWriteError(error, version, ratingId);
      rethrow;
    }
    await _refreshAfterWrite();
  }

  /// 401(AUTH401_2/3/4)만 세션을 정리합니다. 403은 권한 부족이라 로그아웃하지 않습니다.
  Future<void> _handleWriteError(
    DioException error,
    int version,
    int ratingId,
  ) async {
    if (_disposed) return;
    if (isSessionExpiredError(error)) {
      await _auth.expireSession(version: version);
      return;
    }
    if (shouldRefreshAfterRatingError(error)) {
      if (apiErrorCode(error) == 'RATING404_1') {
        // 서버에 없는 평점은 세션 기록에서도 지웁니다.
        _sessionRatings.remove(ratingId);
      }
      await load();
    }
    if (_disposed) return;
    message = writeErrorMessage(error);
    notifyListeners();
  }

  void startEditing() {
    isEditing = true;
    selectedRatingIds.clear();
    notifyListeners();
  }

  void cancelEditing() {
    isEditing = false;
    selectedRatingIds.clear();
    notifyListeners();
  }

  void toggleSelected(int ratingId) {
    if (!selectedRatingIds.remove(ratingId)) selectedRatingIds.add(ratingId);
    notifyListeners();
  }

  /// 선택한 항목을 순서대로 삭제하고 실패한 개수를 반환합니다. 실패한 항목은 선택 상태로 남깁니다.
  Future<int> deleteSelectedRatings() async {
    if (isDeletingSelected || selectedRatingIds.isEmpty) return 0;
    final version = _auth.sessionVersion;
    isDeletingSelected = true;
    notifyListeners();
    var failed = 0;
    try {
      for (final ratingId in selectedRatingIds.toList()) {
        try {
          await _service.deleteRating(ratingId);
          selectedRatingIds.remove(ratingId);
          _sessionRatings.remove(ratingId);
        } on DioException catch (error) {
          if (isSessionExpiredError(error)) {
            await _auth.expireSession(version: version);
            return selectedRatingIds.length;
          }
          failed++;
        }
      }
    } finally {
      isDeletingSelected = false;
      if (selectedRatingIds.isEmpty) isEditing = false;
      if (!_disposed) notifyListeners();
    }
    await _refreshAfterWrite();
    return failed;
  }

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }
}
