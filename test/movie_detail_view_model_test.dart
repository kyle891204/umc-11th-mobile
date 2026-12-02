import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/view_models/movie_detail_view_model.dart';
import 'package:movielog/view_models/submit_status.dart';

import 'support/fake_member_services.dart';
import 'support/fake_tmdb_movie_service.dart';

void main() {
  test('회원가입 전에는 평점을 등록할 수 없다', () async {
    final viewModel = MovieDetailViewModel(
      FakeTmdbMovieService(),
      FakeRatingApiService(const []),
      movieId: 550,
      memberId: null,
    );
    await viewModel.load();
    expect(viewModel.canRate, isFalse);

    await viewModel.createRating(score: 5);
    expect(viewModel.submitStatus, SubmitStatus.error);
  });

  test('TMDB 영화 ID로 평점을 등록한다', () async {
    final ratings = FakeRatingApiService(const []);
    final viewModel = MovieDetailViewModel(
      FakeTmdbMovieService(),
      ratings,
      movieId: 550,
      memberId: 42,
    );
    await viewModel.load();

    await viewModel.createRating(score: 4, comment: '재밌어요');

    expect(viewModel.submitStatus, SubmitStatus.success);
    expect(ratings.createdRequests.single.movieId, 550);
    expect(ratings.createdRequests.single.score, 4);
  });

  test('이미 평점을 남긴 영화(409)는 서버 message를 보여준다', () async {
    final ratings = FakeRatingApiService(const [])
      ..createError = commonError(409, 'COMMON409', '이미 이 영화에 평점을 남기셨습니다.');
    final viewModel = MovieDetailViewModel(
      FakeTmdbMovieService(),
      ratings,
      movieId: 550,
      memberId: 42,
    );
    await viewModel.load();

    await viewModel.createRating(score: 4);

    expect(viewModel.submitStatus, SubmitStatus.error);
    expect(viewModel.submitMessage, '이미 이 영화에 평점을 남기셨습니다.');
  });
}
