import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/models/rating_request.dart';
import '../data/models/rating_with_movie.dart';
import '../data/models/tmdb_movie_detail_dto.dart';
import '../data/services/rating_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_status.dart';

class MyRatingsViewModel extends ChangeNotifier {
  MyRatingsViewModel(this._service, this._movieService, this.memberId);

  final RatingApiService _service;
  final TmdbMovieService _movieService;
  final int memberId;

  /// 같은 movieId는 한 번만 조회합니다. 404로 없는 영화는 null로 캐시합니다.
  final Map<int, TmdbMovieDetailDto?> _movieCache = {};
  int _requestVersion = 0;
  bool _disposed = false;

  List<RatingWithMovie> ratings = const [];
  LoadStatus status = LoadStatus.idle;
  String? message;

  /// 저장은 성공했지만 목록 재조회가 실패했을 때의 안내
  String? refreshWarning;

  /// Challenge: 다중 선택 삭제
  bool isEditing = false;
  final Set<int> selectedRatingIds = {};
  bool isDeletingSelected = false;

  Future<void> load() async {
    final version = ++_requestVersion;
    status = LoadStatus.loading;
    message = null;
    notifyListeners();

    bool isStale() => _disposed || version != _requestVersion;

    try {
      final rawRatings = await _service.fetchMyRatings(memberId);
      if (isStale()) return;
      final entries = <RatingWithMovie>[];
      var missingMovies = 0;
      for (final rating in rawRatings) {
        if (isStale()) return;
        if (!_movieCache.containsKey(rating.movieId)) {
          try {
            _movieCache[rating.movieId] = await _movieService.findMovieById(
              rating.movieId,
            );
          } on DioException {
            // 일시적인 네트워크 실패는 캐시하지 않고 다음 로딩에서 다시 시도합니다.
          }
        }
        final movie = _movieCache[rating.movieId];
        if (movie == null) missingMovies++;
        entries.add(RatingWithMovie(rating: rating, movie: movie));
      }
      if (isStale()) return;
      ratings = entries;
      status = entries.isEmpty ? LoadStatus.empty : LoadStatus.success;
      if (missingMovies > 0) {
        message = '일부 영화 정보를 가져오지 못해 제목·포스터를 대신 표시합니다.';
      }
    } on DioException catch (error) {
      if (isStale()) return;
      status = LoadStatus.error;
      message = writeMyRatingsErrorMessage(error);
    }
    if (!isStale()) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }

  Future<void> _refreshAfterWrite() async {
    await load();
    if (_disposed) return;
    refreshWarning = status == LoadStatus.error
        ? '저장은 완료됐지만 목록을 불러오지 못했습니다. 조회만 다시 시도해 주세요.'
        : null;
    notifyListeners();
  }

  /// 쓰기 실패만 rethrow해서 Dialog가 실패로 처리하게 합니다. 재조회 실패는 다시 던지지 않습니다.
  Future<void> updateRating({
    required int ratingId,
    required int score,
    String? comment,
  }) async {
    try {
      await _service.updateRating(
        memberId: memberId,
        ratingId: ratingId,
        request: UpdateRatingRequest(score: score, comment: comment),
      );
    } on DioException catch (error) {
      await _handleWriteError(error);
      rethrow;
    }
    await _refreshAfterWrite();
  }

  Future<void> deleteRating(int ratingId) async {
    try {
      await _service.deleteRating(memberId: memberId, ratingId: ratingId);
    } on DioException catch (error) {
      await _handleWriteError(error);
      rethrow;
    }
    await _refreshAfterWrite();
  }

  /// 403·404면 목록을 다시 맞춘 뒤 서버 message를 남깁니다. (재조회가 message를 지우지 않도록 순서를 지킵니다.)
  Future<void> _handleWriteError(DioException error) async {
    if (_disposed) return;
    if (shouldRefreshAfterRatingError(error)) await load();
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

  /// 선택한 항목을 순서대로 삭제합니다. 실패한 항목은 선택 상태로 남기고 실패 개수를 반환합니다.
  Future<int> deleteSelectedRatings() async {
    if (isDeletingSelected || selectedRatingIds.isEmpty) return 0;
    isDeletingSelected = true;
    notifyListeners();
    var failed = 0;
    try {
      for (final ratingId in selectedRatingIds.toList()) {
        try {
          await _service.deleteRating(memberId: memberId, ratingId: ratingId);
          selectedRatingIds.remove(ratingId);
        } on DioException {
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
}
