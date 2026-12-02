import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/models/tmdb_movie_detail_dto.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_status.dart';

class MovieDetailViewModel extends ChangeNotifier {
  MovieDetailViewModel(this._service, {required this.movieId});

  final TmdbMovieService _service;

  /// TMDB 영화 ID. 평점·즐겨찾기 API의 movieId로 그대로 사용합니다.
  final int? movieId;

  TmdbMovieDetailDto? movie;
  LoadStatus status = LoadStatus.idle;
  bool _disposed = false;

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
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
