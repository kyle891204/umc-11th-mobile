import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:movielog/data/services/sign_up_service.dart';
import 'package:movielog/data/services/rating_api_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/preferences/genre_preference.dart';
import 'package:movielog/router/app_router.dart';
import 'package:movielog/screens/movie_detail/movie_detail_screen.dart';
import 'package:movielog/theme/app_theme.dart';
import 'package:movielog/view_models/learning_member_session.dart';

import 'support/fake_member_services.dart';
import 'support/fake_tmdb_movie_service.dart';

Widget _app({int? memberId}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<LearningMemberSession>(
      create: (_) {
        final session = LearningMemberSession();
        if (memberId != null) session.setMember(id: memberId);
        return session;
      },
    ),
    Provider<TmdbMovieService>(create: (_) => FakeTmdbMovieService()),
    Provider<GenrePreference>(create: (_) => GenrePreference()),
    Provider<SignUpService>(create: (_) => FakeSignUpService()),
    Provider<RatingApiService>(
      create: (_) =>
          FakeRatingApiService([fakeRating(1, 550, comment: '최고의 영화!')]),
    ),
  ],
  child: MaterialApp.router(
    theme: AppTheme.light,
    routerConfig: AppRouter.router,
  ),
);

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('시작하기를 누르면 뒤로 가기 없는 회원가입 화면으로 이동한다', (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('회원가입'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('/movies/:movieId 경로는 TMDB id로 상세 화면을 보여준다', (tester) async {
    await tester.pumpWidget(_app());
    AppRouter.router.go('/movies');
    await tester.pumpAndSettle();
    expect(find.text('전체'), findsOneWidget);

    AppRouter.router.push('/movies/550');
    await tester.pumpAndSettle();
    expect(find.byType(MovieDetailScreen), findsOneWidget);
    expect(find.text('영화 550'), findsOneWidget);
    expect(find.text('줄거리 정보가 없어요.'), findsOneWidget);
  });

  testWidgets('회원가입 전에는 내가 등록한 평점 대신 가입 안내를 보여준다', (tester) async {
    await tester.pumpWidget(_app());
    AppRouter.router.go('/my');
    await tester.pumpAndSettle();
    await tester.tap(find.text('내가 등록한 평점'));
    await tester.pumpAndSettle();
    expect(find.text('학습용 회원가입이 필요합니다.'), findsOneWidget);
  });

  testWidgets('마이페이지에서 NavigationBar 없는 내가 등록한 평점 화면으로 이동한다', (tester) async {
    await tester.pumpWidget(_app(memberId: 42));
    AppRouter.router.go('/my');
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('내가 등록한 평점'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('최고의 영화!'), findsOneWidget);
    expect(find.text('영화 550'), findsOneWidget);
  });
}
