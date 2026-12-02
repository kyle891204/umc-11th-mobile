import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/models/rating_request.dart';
import '../data/models/tmdb_movie_detail_dto.dart';
import '../data/services/rating_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_status.dart';
import 'submit_status.dart';

class MovieDetailViewModel extends ChangeNotifier {
  MovieDetailViewModel(
    this._service,
    this._ratingService, {
    required this.movieId,
    required this.memberId,
  });

  final TmdbMovieService _service;
  final RatingApiService _ratingService;

  /// TMDB 영화 ID. 평점 API의 movieId로 그대로 사용합니다.
  final int? movieId;

  /// 학습용 현재 회원. 로그인 인증은 아닙니다.
  final int? memberId;

  TmdbMovieDetailDto? movie;
  LoadStatus status = LoadStatus.idle;

  SubmitStatus submitStatus = SubmitStatus.idle;
  String? submitMessage;
  bool _disposed = false;

  bool get canRate => memberId != null && movie != null;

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

  Future<void> createRating({required int score, String? comment}) async {
    final member = memberId;
    final movie = this.movie;
    if (member == null || movie == null) {
      submitStatus = SubmitStatus.error;
      submitMessage = '먼저 회원가입을 완료해 주세요.';
      _notify();
      return;
    }
    if (submitStatus == SubmitStatus.submitting) return;
    submitStatus = SubmitStatus.submitting;
    submitMessage = null;
    _notify();
    try {
      await _ratingService.createRating(
        memberId: member,
        request: CreateRatingRequest(
          movieId: movie.id,
          score: score,
          comment: comment,
        ),
      );
      if (_disposed) return;
      submitStatus = SubmitStatus.success;
    } on DioException catch (error) {
      if (_disposed) return;
      submitStatus = SubmitStatus.error;
      submitMessage = writeErrorMessage(error);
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
