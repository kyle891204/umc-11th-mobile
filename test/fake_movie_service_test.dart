import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/services/fake_movie_service.dart';

void main() {
  const service = FakeMovieService(delay: Duration.zero);

  test('success 모드는 Mock 영화 목록을 반환한다', () async {
    expect(await service.fetchMovies(), isNotEmpty);
  });

  test('empty 모드는 빈 목록을 반환한다', () async {
    expect(await service.fetchMovies(mode: MovieLoadMode.empty), isEmpty);
  });

  test('failure 모드는 MovieLoadException을 던진다', () {
    expect(
      service.fetchMovies(mode: MovieLoadMode.failure),
      throwsA(isA<MovieLoadException>()),
    );
  });

  test('지연이 timeout보다 길면 MovieLoadException을 던진다', () {
    const slow = FakeMovieService(
      delay: Duration(milliseconds: 50),
      timeout: Duration(milliseconds: 10),
    );
    expect(slow.fetchMovies(), throwsA(isA<MovieLoadException>()));
  });
}
