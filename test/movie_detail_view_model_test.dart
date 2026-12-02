import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/view_models/movie_detail_view_model.dart';
import 'package:movielog/view_models/session_ratings_store.dart';
import 'package:movielog/view_models/submit_status.dart';

import 'support/fake_auth.dart';
import 'support/fake_member_services.dart';
import 'support/fake_tmdb_movie_service.dart';

void main() {
  late FakeRatingApiService ratings;
  late SessionRatingsStore store;

  setUp(() {
    ratings = FakeRatingApiService(const []);
    store = SessionRatingsStore();
  });

  Future<MovieDetailViewModel> createViewModel(AuthViewModel auth) async {
    final viewModel = MovieDetailViewModel(
      FakeTmdbMovieService(),
      ratings,
      auth,
      store,
      movieId: 550,
    );
    await viewModel.load();
    return viewModel;
  }

  test('토큰으로 평점을 등록하고 응답 Rating을 세션 기록에 담는다', () async {
    final viewModel = await createViewModel(await signedInAuth());
    await viewModel.createRating(score: 4, comment: '재밌어요');

    expect(viewModel.submitStatus, SubmitStatus.success);
    expect(ratings.createdRequests.single.toJson(), {
      'movieId': 550,
      'score': 4,
      'comment': '재밌어요',
    });
    expect(store.ratings.single.movieId, 550);
  });

  test('RATING409_1은 기존 기록을 확인하라고 안내하고 로그인을 유지한다', () async {
    final auth = await signedInAuth();
    ratings.createError = commonError(
      409,
      'RATING409_1',
      '이미 이 영화에 평점을 남기셨습니다.',
    );
    final viewModel = await createViewModel(auth);
    await viewModel.createRating(score: 4);

    expect(viewModel.submitStatus, SubmitStatus.error);
    expect(viewModel.submitMessage, contains('이미 이 영화에 평점을 남겼어요'));
    expect(auth.status, AuthStatus.signedIn);
  });

  test('세션 만료(401)면 세션을 정리한다', () async {
    final auth = await signedInAuth();
    ratings.createError = expiredError();
    final viewModel = await createViewModel(auth);
    await viewModel.createRating(score: 4);

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.sessionExpired, isTrue);
  });
}
