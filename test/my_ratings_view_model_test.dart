import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/data/models/rating_dto.dart';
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
      sampleMemberId,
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
      sampleMemberId,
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
      sampleMemberId,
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
}
