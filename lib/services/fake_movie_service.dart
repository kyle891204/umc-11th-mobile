import '../data/mock_movies.dart';
import '../models/movie.dart';

enum MovieLoadMode { success, empty, failure }

class MovieLoadException implements Exception {
  const MovieLoadException(this.message);

  final String message;

  @override
  String toString() => 'MovieLoadException: $message';
}

/// 4주차 Mock Service. 화면은 이 클래스가 Future.delayed를 쓰는지,
/// 실제 API를 호출하는지 모르도록 fetchMovies()만 호출합니다.
// TODO(5주차 유저별 평점 조회 API): 실제 API Service로 교체할 위치
class FakeMovieService {
  const FakeMovieService({
    this.delay = const Duration(seconds: 1),
    this.timeout = const Duration(seconds: 5),
  });

  final Duration delay;
  final Duration timeout;

  Future<List<Movie>> fetchMovies({
    MovieLoadMode mode = MovieLoadMode.success,
  }) {
    return _load(mode).timeout(
      timeout,
      onTimeout: () => throw const MovieLoadException('요청 시간이 초과되었습니다.'),
    );
  }

  Future<List<Movie>> _load(MovieLoadMode mode) async {
    await Future<void>.delayed(delay);
    return switch (mode) {
      MovieLoadMode.success => movies,
      MovieLoadMode.empty => const [],
      MovieLoadMode.failure => throw const MovieLoadException(
        '영화를 불러오지 못했습니다.',
      ),
    };
  }
}
