import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/network/api_error.dart';
import '../data/models/rating_request.dart';
import '../data/models/tmdb_movie_detail_dto.dart';
import '../data/services/rating_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'auth_view_model.dart';
import 'load_status.dart';
import 'session_ratings_store.dart';
import 'submit_status.dart';

class MovieDetailViewModel extends ChangeNotifier {
  MovieDetailViewModel(
    this._service,
    this._ratingService,
    this._auth,
    this._sessionRatings, {
    required this.movieId,
  });

  final TmdbMovieService _service;
  final RatingApiService _ratingService;
  final AuthViewModel _auth;
  final SessionRatingsStore _sessionRatings;

  /// TMDB 영화 ID. 평점 API의 movieId로 그대로 사용합니다.
  final int? movieId;

  TmdbMovieDetailDto? movie;
  LoadStatus status = LoadStatus.idle;

  SubmitStatus submitStatus = SubmitStatus.idle;
  String? submitMessage;
  bool _disposed = false;

  bool get canRate => _auth.isSignedIn && movie != null;

  Future<void> load() async {
    final id = movieId;
    if (id == null) {
      status = LoadStatus.empty;
      notifyListeners();
      return;
    }
    status = LoadStatus.loading;
    notifyListeners();
    try {
      movie = await _service.fetchMovieDetail(id);
      status = LoadStatus.success;
    } on DioException catch (error) {
      status = error.response?.statusCode == 404
          ? LoadStatus.empty
          : LoadStatus.error;
    }
    _notify();
  }

  /// 사용자는 Authorization 헤더로 식별하므로 memberId를 보내지 않습니다.
  Future<void> createRating({required int score, String? comment}) async {
    final movie = this.movie;
    if (!_auth.isSignedIn || movie == null) {
      submitStatus = SubmitStatus.error;
      submitMessage = '먼저 로그인해 주세요.';
      _notify();
      return;
    }
    if (submitStatus == SubmitStatus.submitting) return;
    final version = _auth.sessionVersion;
    submitStatus = SubmitStatus.submitting;
    submitMessage = null;
    _notify();
    try {
      final created = await _ratingService.createRating(
        CreateRatingRequest(movieId: movie.id, score: score, comment: comment),
      );
      if (_disposed || version != _auth.sessionVersion) return;
      _sessionRatings.upsert(created);
      submitStatus = SubmitStatus.success;
    } on DioException catch (error) {
      if (_disposed || version != _auth.sessionVersion) return;
      submitStatus = SubmitStatus.error;
      if (isSessionExpiredError(error)) {
        submitMessage = '로그인이 만료됐어요.';
        _notify();
        await _auth.expireSession(version: version);
        return;
      }
      submitMessage = apiErrorCode(error) == 'RATING409_1'
          ? '이미 이 영화에 평점을 남겼어요. 마이페이지에서 기존 평점을 확인해 주세요.'
          : writeErrorMessage(error);
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
