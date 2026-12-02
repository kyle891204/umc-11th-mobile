import 'package:flutter_test/flutter_test.dart';

import 'package:dio/dio.dart';

import 'package:movielog/data/models/rating_dto.dart';
import 'package:movielog/data/models/rating_request.dart';
import 'package:movielog/data/models/tmdb_movie_detail_dto.dart';
import 'package:movielog/view_models/load_status.dart';
import 'package:movielog/view_models/my_ratings_view_model.dart';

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

  test('평점마다 TMDB 영화를 붙이고 같은 movieId는 한 번만 조회한다', () async {
    final tmdb = _CountingTmdbService();
    final viewModel = MyRatingsViewModel(
      FakeRatingApiService([
        fakeRating(1, 550),
        fakeRating(2, 550),
        fakeRating(3, 680),
      ]),
      tmdb,
      1,
    );
    await viewModel.load();

    expect(viewModel.status, LoadStatus.success);
    expect(viewModel.ratings.map((entry) => entry.movie?.id), [550, 550, 680]);
    expect(tmdb.requested, [550, 680]);
  });

  test('TMDB에 없는 영화가 있어도 평점은 유지하고 안내 문구를 남긴다', () async {
    final tmdb = _CountingTmdbService()..missing.add(13);
    final viewModel = MyRatingsViewModel(
      FakeRatingApiService([fakeRating(1, 13)]),
      tmdb,
      1,
    );
    await viewModel.load();

    expect(viewModel.status, LoadStatus.success);
    expect(viewModel.ratings.single.movie, isNull);
    expect(viewModel.message, isNotNull);
  });

  test('빈 배열은 Empty, 404는 Error로 구분한다', () async {
    final empty = MyRatingsViewModel(
      FakeRatingApiService(const []),
      FakeTmdbMovieService(),
      1,
    );
    await empty.load();
    expect(empty.status, LoadStatus.empty);

    final notFound = MyRatingsViewModel(
      FakeRatingApiService(const [])..failStatus = 404,
      FakeTmdbMovieService(),
      999,
    );
    await notFound.load();
    expect(notFound.status, LoadStatus.error);
    expect(notFound.message, '존재하지 않는 회원입니다.');
  });

  group('v6 평점 요청 모델', () {
    test('빈 코멘트는 등록 body에서 생략한다', () {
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
    late MyRatingsViewModel viewModel;

    setUp(() async {
      service = FakeRatingApiService([
        fakeRating(1, 550, comment: '좋아요'),
        fakeRating(2, 680),
      ]);
      viewModel = MyRatingsViewModel(service, FakeTmdbMovieService(), 42);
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

    test('403은 서버 message를 남기고 예외를 다시 던진다', () async {
      service.forbiddenIds.add(1);
      await expectLater(
        viewModel.deleteRating(1),
        throwsA(isA<DioException>()),
      );
      expect(viewModel.message, '본인이 작성한 평점만 수정하거나 삭제할 수 있습니다.');
      expect(viewModel.ratings.length, 2);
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
