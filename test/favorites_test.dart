import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/data/models/favorite_check_dto.dart';
import 'package:movielog/data/models/tmdb_movie_detail_dto.dart';
import 'package:movielog/view_models/favorite_detail_view_model.dart';
import 'package:movielog/view_models/favorites_view_model.dart';
import 'package:movielog/view_models/load_phase.dart';

import 'support/fake_auth.dart';
import 'support/fake_member_services.dart';
import 'support/fake_tmdb_movie_service.dart';

class _PartlyMissingTmdb extends FakeTmdbMovieService {
  _PartlyMissingTmdb(this.missing);

  final Set<int> missing;

  @override
  Future<TmdbMovieDetailDto> fetchMovieDetail(int movieId) {
    if (missing.contains(movieId)) throw fakeDioError();
    return super.fetchMovieDetail(movieId);
  }
}

void main() {
  const email = 'kyle@movielog.com';
  late SessionGuard guard;
  var expiredCalls = 0;

  setUp(() {
    guard = SessionGuard()..startSession(email);
    expiredCalls = 0;
  });

  Future<void> onExpired() async => expiredCalls++;

  FavoriteDetailViewModel detail(
    FakeFavoriteApiService api, {
    int movieId = 550,
  }) => FavoriteDetailViewModel(
    movieId: movieId,
    favoriteApi: api,
    sessionGuard: guard,
    accountId: email,
    onSessionExpired: onExpired,
  );

  test('여부 조회 응답에 movieId가 없어도 요청한 movieId를 담는다', () {
    expect(
      FavoriteCheckDto.fromJson({'isFavorite': true}, movieId: 550).movieId,
      550,
    );
    expect(
      () => FavoriteCheckDto.fromJson({'isFavorite': 'yes'}, movieId: 1),
      throwsFormatException,
    );
  });

  group('영화 상세 즐겨찾기', () {
    test('서버 여부를 불러온 뒤 등록·해제는 서버 성공 후에 바뀐다', () async {
      final api = FakeFavoriteApiService();
      final vm = detail(api);
      await vm.toggle();
      expect(vm.isFavorite, isFalse, reason: '여부를 확인하기 전에는 누를 수 없음');

      await vm.load();
      await vm.toggle();
      expect(vm.isFavorite, isTrue);
      expect(api.movieIds, {550});

      await vm.toggle();
      expect(vm.isFavorite, isFalse);
      expect(api.movieIds, isEmpty);
    });

    test('이미 등록(409)이면 POST를 반복하지 않고 서버 여부로 맞춘다', () async {
      final api = FakeFavoriteApiService();
      final vm = detail(api);
      await vm.load();
      api.addOnServer(550);

      await vm.toggle();
      expect(vm.isFavorite, isTrue);
      expect(vm.errorMessage, isNull);
      expect(api.addCalls, 1);
    });

    test('실패하면 이전 아이콘 상태를 유지한다', () async {
      final api = FakeFavoriteApiService()..addError = networkError();
      final vm = detail(api);
      await vm.load();
      await vm.toggle();
      expect(vm.isFavorite, isFalse);
      expect(vm.errorMessage, '즐겨찾기 등록에 실패했습니다.');
    });

    test('세션 만료(401)면 세션 정리를 요청한다', () async {
      final api = FakeFavoriteApiService()..addError = expiredError();
      final vm = detail(api);
      await vm.load();
      await vm.toggle();
      expect(expiredCalls, 1);
    });

    test('다른 세션이 시작되면 이전 세션의 응답을 반영하지 않는다', () async {
      final api = FakeFavoriteApiService([550]);
      final vm = detail(api);
      final loading = vm.load();
      guard.startSession('other@movielog.com');
      await loading;
      expect(vm.hasLoadedStatus, isFalse);
    });
  });

  group('내 즐겨찾기', () {
    FavoritesViewModel list(
      FakeFavoriteApiService api, {
      Set<int> missing = const {},
    }) => FavoritesViewModel(
      favoriteApi: api,
      tmdbApi: _PartlyMissingTmdb(missing),
      sessionGuard: guard,
      accountId: email,
      onSessionExpired: onExpired,
    );

    test('영화 한 건 정보가 실패해도 나머지 카드는 그대로 보여준다', () async {
      final vm = list(FakeFavoriteApiService([550, 680]), missing: {680});
      await vm.refresh();
      expect(vm.phase, LoadPhase.ready);
      expect(vm.items.map((item) => item.hasMovie), [true, false]);
      expect(vm.items.last.errorMessage, isNotNull);
    });

    test('빈 목록과 목록 조회 실패를 구분한다', () async {
      final empty = list(FakeFavoriteApiService());
      await empty.refresh();
      expect(empty.phase, LoadPhase.empty);

      final failed = list(FakeFavoriteApiService()..listError = networkError());
      await failed.refresh();
      expect(failed.phase, LoadPhase.error);
      expect(expiredCalls, 0, reason: '네트워크 실패는 로그아웃하지 않음');
    });

    test('세션이 끝난 뒤에는 조회 결과를 반영하지 않는다', () async {
      final vm = list(FakeFavoriteApiService([550]));
      guard.invalidate();
      await vm.refresh();
      expect(vm.phase, LoadPhase.idle);
      expect(vm.items, isEmpty);
    });
  });
}
