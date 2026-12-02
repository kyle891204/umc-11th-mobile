import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/core/utils/map_bounded.dart';
import 'package:movielog/view_models/load_phase.dart';
import 'package:movielog/view_models/movie_list_view_model.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';

import 'support/fake_tmdb_movie_service.dart';

void main() {
  test('첫 page만 불러오고 더 보기로 다음 page를 중복 없이 이어 붙인다', () async {
    final tmdb = FakeTmdbMovieService(pageSize: 20, totalPages: 3);
    final vm = PagedMoviesViewModel(tmdbApi: tmdb);
    await vm.loadInitial();
    expect(vm.phase, LoadPhase.ready);
    expect(vm.movies.length, 20);
    expect(vm.nextPage, 2);

    await vm.loadNextPage();
    // Fake는 page마다 5개씩 겹치므로 15개만 추가됩니다.
    expect(vm.movies.length, 35);
    expect(vm.movies.map((movie) => movie.id).toSet().length, 35);
    expect(tmdb.requestedPages, [1, 2]);
  });

  test('다음 page가 실패하면 기존 목록과 nextPage를 유지하고 같은 page를 다시 요청한다', () async {
    final tmdb = FakeTmdbMovieService()..failingPages.add(2);
    final vm = PagedMoviesViewModel(tmdbApi: tmdb);
    await vm.loadInitial();
    await vm.loadNextPage();

    expect(vm.loadMoreError, isNotNull);
    expect(vm.movies.length, 20);
    expect(vm.nextPage, 2);

    tmdb.failingPages.clear();
    await vm.loadNextPage();
    expect(vm.loadMoreError, isNull);
    expect(tmdb.requestedPages, [1, 2, 2]);
  });

  test('마지막 page 뒤에는 더 요청하지 않는다', () async {
    final tmdb = FakeTmdbMovieService(totalPages: 1);
    final vm = PagedMoviesViewModel(tmdbApi: tmdb);
    await vm.loadInitial();
    expect(vm.hasMore, isFalse);
    await vm.loadNextPage();
    expect(tmdb.requestedPages, [1]);
  });

  test('조건을 바꾸면 이전 조건의 늦은 응답을 버린다', () async {
    final gate = Completer<void>();
    final tmdb = FakeTmdbMovieService()..discoverGate = gate;
    final vm = PagedMoviesViewModel(tmdbApi: tmdb);
    final slow = vm.loadInitial(genreId: 18); // 응답이 gate에서 멈춥니다.
    tmdb.discoverGate = null;
    await vm.loadInitial(genreId: 878);
    final newIds = vm.movies.map((movie) => movie.id).toList();

    gate.complete(); // 이전 장르(18)의 응답이 이제서야 도착합니다.
    await slow;

    expect(vm.condition.genreId, 878);
    expect(vm.movies.map((movie) => movie.id).toList(), newIds);
    expect(newIds.every((id) => id >= 878000), isTrue);
  });

  test('검색은 query로 Search API를 호출하고 결과가 없으면 empty', () async {
    final tmdb = FakeTmdbMovieService();
    final vm = PagedMoviesViewModel(tmdbApi: tmdb);
    await vm.loadInitial(query: ' 어벤져스 ');
    expect(tmdb.searchQueries, ['어벤져스']);
    expect(vm.phase, LoadPhase.ready);

    await vm.loadInitial(query: '없는영화');
    expect(vm.phase, LoadPhase.empty);
  });

  test('영화 목록은 장르를 바꾸면 첫 page부터 with_genres로 다시 요청한다', () async {
    final tmdb = FakeTmdbMovieService();
    final vm = MovieListViewModel(tmdbApi: tmdb);
    await vm.start();
    expect(vm.genres, isNotEmpty);
    tmdb.requestedPages.clear();
    tmdb.requestedGenres.clear();

    await vm.selectGenre(878);
    expect(vm.selectedGenreId, 878);
    expect(tmdb.requestedPages, [1]);
    expect(tmdb.requestedGenres, [878]);
  });

  test('mapBounded는 순서를 유지하고 동시 실행 수를 제한한다', () async {
    var running = 0;
    var maxRunning = 0;
    final result = await mapBounded<int, int>(List.generate(12, (i) => i), 5, (
      value,
    ) async {
      running++;
      maxRunning = running > maxRunning ? running : maxRunning;
      await Future<void>.delayed(const Duration(milliseconds: 1));
      running--;
      return value * 2;
    });
    expect(result, List.generate(12, (i) => i * 2));
    expect(maxRunning, lessThanOrEqualTo(5));
  });
}
