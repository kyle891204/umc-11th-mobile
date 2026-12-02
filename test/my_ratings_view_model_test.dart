import 'package:flutter_test/flutter_test.dart';

import 'package:dio/dio.dart';

import 'package:movielog/data/models/rating_dto.dart';
import 'package:movielog/data/models/rating_request.dart';
import 'package:movielog/data/models/tmdb_movie_detail_dto.dart';
import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/view_models/load_status.dart';
import 'package:movielog/view_models/my_ratings_view_model.dart';
import 'package:movielog/view_models/session_ratings_store.dart';

import 'support/fake_auth.dart';

import 'support/fake_member_services.dart';
import 'support/fake_tmdb_movie_service.dart';

class _CountingTmdbService extends FakeTmdbMovieService {
  final requested = <int>[];
  final missing = <int>{};

  @override
  Future<TmdbMovieDetailDto> fetchMovieDetail(int movieId) {
    requested.add(movieId);
    if (missing.contains(movieId)) throw fakeDioError(404);
    return super.fetchMovieDetail(movieId);
  }
}

void main() {
  test('RatingDto는 comment가 null인 응답도 변환한다', () {
    final rating = RatingDto.fromJson({
      'ratingId': 3,
      'movieId': 13,
      'score': 3,
      'comment': null,
      'createdAt': '2026-12-01T19:00:18.647Z',
      'updatedAt': '2026-12-01T19:00:18.647Z',
    });
    expect(rating.comment, isNull);
    expect(rating.createdAt.isUtc, isTrue);
  });

  Future<MyRatingsViewModel> createViewModel(
    FakeRatingApiService service, {
    FakeTmdbMovieService? tmdb,
    int? memberId = 42,
    AuthViewModel? auth,
    SessionRatingsStore? store,
  }) async {
    return MyRatingsViewModel(
      service,
      tmdb ?? _CountingTmdbService(),
      auth ?? await signedInAuth(),
      store ?? SessionRatingsStore(),
      memberId: memberId,
    );
  }

  test('평점마다 TMDB 영화를 붙이고 같은 movieId는 한 번만 조회한다', () async {
    final tmdb = _CountingTmdbService();
    final viewModel = await createViewModel(
      FakeRatingApiService([
        fakeRating(1, 550),
        fakeRating(2, 550),
        fakeRating(3, 680),
      ]),
      tmdb: tmdb,
    );
    await viewModel.load();

    expect(viewModel.status, LoadStatus.success);
    expect(viewModel.ratings.map((entry) => entry.movie?.id), [550, 550, 680]);
    expect(tmdb.requested, [550, 680]);
  });

  test('TMDB에 없는 영화가 있어도 평점은 유지하고 안내 문구를 남긴다', () async {
    final tmdb = _CountingTmdbService()..missing.add(13);
    final viewModel = await createViewModel(
      FakeRatingApiService([fakeRating(1, 13)]),
      tmdb: tmdb,
    );
    await viewModel.load();

    expect(viewModel.status, LoadStatus.success);
    expect(viewModel.ratings.single.movie, isNull);
    expect(viewModel.message, isNotNull);
  });

  test('빈 배열은 Empty, 404는 Error로 구분한다', () async {
    final empty = await createViewModel(FakeRatingApiService(const []));
    await empty.load();
    expect(empty.status, LoadStatus.empty);

    final notFound = await createViewModel(
      FakeRatingApiService(const [])..failStatus = 404,
      memberId: 999,
    );
    await notFound.load();
    expect(notFound.status, LoadStatus.error);
    expect(notFound.message, '존재하지 않는 회원입니다.');
  });

  test('memberId를 모르면 이번 세션에서 등록한 평점만 보여준다', () async {
    final store = SessionRatingsStore()..upsert(fakeRating(7, 550));
    final viewModel = await createViewModel(
      FakeRatingApiService([fakeRating(1, 680)]),
      memberId: null,
      store: store,
    );
    await viewModel.load();

    expect(viewModel.isSessionOnly, isTrue);
    expect(viewModel.ratings.map((entry) => entry.rating.ratingId), [7]);
  });

  group('v7 평점 요청 모델', () {
    test('빈 코멘트는 등록 body에서 생략하고 memberId를 넣지 않는다', () {
      expect(
        const CreateRatingRequest(
          movieId: 550,
          score: 5,
          comment: '  ',
        ).toJson(),
        {'movieId': 550, 'score': 5},
      );
    });

    test('수정 body는 comment를 항상 포함해 유지·삭제 의도를 드러낸다', () {
      expect(const UpdateRatingRequest(score: 3).toJson(), {
        'score': 3,
        'comment': null,
      });
    });

    test('서버 점수는 1~5 정수만 허용한다', () {
      expect(validateServerScore(4), 4);
      expect(() => validateServerScore(3.5), throwsArgumentError);
      expect(() => validateServerScore(0), throwsArgumentError);
    });
  });

  group('수정·삭제', () {
    late FakeRatingApiService service;
    late AuthViewModel auth;
    late MyRatingsViewModel viewModel;

    setUp(() async {
      service = FakeRatingApiService([
        fakeRating(1, 550, comment: '좋아요'),
        fakeRating(2, 680),
      ]);
      auth = await signedInAuth();
      viewModel = await createViewModel(service, auth: auth);
      await viewModel.load();
    });

    test('수정에 성공하면 목록을 다시 조회한다', () async {
      await viewModel.updateRating(ratingId: 1, score: 2, comment: '다시 보니 별로');
      expect(viewModel.ratings.first.rating.score, 2);
      expect(viewModel.ratings.first.rating.comment, '다시 보니 별로');
    });

    test('마지막 항목까지 삭제하면 Empty가 된다', () async {
      await viewModel.deleteRating(1);
      await viewModel.deleteRating(2);
      expect(viewModel.status, LoadStatus.empty);
    });

    test('RATING403_1은 서버 message를 남기고 로그아웃하지 않는다', () async {
      service.forbiddenIds.add(1);
      await expectLater(
        viewModel.deleteRating(1),
        throwsA(isA<DioException>()),
      );
      expect(viewModel.message, '본인이 작성한 평점만 수정하거나 삭제할 수 있습니다.');
      expect(viewModel.ratings.length, 2);
      expect(auth.status, AuthStatus.signedIn);
    });

    test('세션 만료(401)는 세션을 정리한다', () async {
      service.writeError = expiredError();
      await expectLater(
        viewModel.deleteRating(1),
        throwsA(isA<DioException>()),
      );
      expect(auth.status, AuthStatus.signedOut);
    });

    test('다중 삭제 중 일부만 실패하면 실패한 항목만 선택 상태로 남는다', () async {
      service.forbiddenIds.add(2);
      viewModel.startEditing();
      viewModel.toggleSelected(1);
      viewModel.toggleSelected(2);

      final failed = await viewModel.deleteSelectedRatings();

      expect(failed, 1);
      expect(viewModel.selectedRatingIds, {2});
      expect(viewModel.ratings.map((entry) => entry.rating.ratingId), [2]);
      expect(viewModel.isDeletingSelected, isFalse);
    });
  });
}
