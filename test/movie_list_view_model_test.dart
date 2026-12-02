import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/view_models/load_status.dart';
import 'package:movielog/view_models/movie_home_view_model.dart';
import 'package:movielog/view_models/movie_list_view_model.dart';

import 'support/fake_tmdb_movie_service.dart';

void main() {
  test('인기 영화는 결과가 5개보다 적어도 있는 만큼만 보관한다', () async {
    final viewModel = MovieHomeViewModel(FakeTmdbMovieService());
    await viewModel.loadPopular();
    expect(viewModel.status, LoadStatus.success);
    expect(viewModel.popularMovies.length, 3);
  });

  test('Discover 결과를 중복 없이 최대 30개까지 모은다', () async {
    final service = FakeTmdbMovieService();
    final viewModel = MovieListViewModel(service);
    final movies = await viewModel.fetchUpToThirtyMovies();

    expect(movies.length, 30);
    expect(movies.map((movie) => movie.id).toSet().length, 30);
    expect(service.requestedPages, [1, 2]);
  });

  test('전체 결과가 30개보다 적으면 있는 만큼만 반환한다', () async {
    final viewModel = MovieListViewModel(
      FakeTmdbMovieService(pageSize: 10, totalPages: 1),
    );
    expect((await viewModel.fetchUpToThirtyMovies()).length, 10);
  });

  test('장르를 선택하면 with_genres로 page 1부터 다시 요청한다', () async {
    final service = FakeTmdbMovieService();
    final viewModel = MovieListViewModel(service);
    await viewModel.loadInitial();
    service.requestedPages.clear();
    service.requestedGenres.clear();

    await viewModel.selectGenre(878);

    expect(viewModel.selectedGenreId, 878);
    expect(service.requestedPages.first, 1);
    expect(service.requestedGenres.toSet(), {878});
    expect(viewModel.status, LoadStatus.success);
  });

  test('요청이 진행 중이면 장르를 바꿀 수 없다', () async {
    final service = FakeTmdbMovieService();
    final viewModel = MovieListViewModel(service);
    final loading = viewModel.loadInitial();
    await viewModel.selectGenre(18);
    await loading;
    expect(viewModel.selectedGenreId, isNull);
  });

  test('최초 로드 실패는 error 상태가 된다', () async {
    final service = FakeTmdbMovieService()..fail = true;
    final viewModel = MovieListViewModel(service);
    await viewModel.loadInitial();
    expect(viewModel.status, LoadStatus.error);
    expect(viewModel.message, isNotNull);
  });

  test('새로고침이 실패하면 기존 목록을 유지하고 refreshError를 남긴다', () async {
    final service = FakeTmdbMovieService();
    final viewModel = MovieListViewModel(service);
    await viewModel.loadInitial();
    final before = viewModel.movies;

    service.fail = true;
    await viewModel.refresh();

    expect(viewModel.status, LoadStatus.success);
    expect(viewModel.movies, before);
    expect(viewModel.refreshError, isNotNull);
  });
}
