import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/preferences/genre_preference.dart';
import 'package:movielog/router/app_router.dart';
import 'package:movielog/screens/movie_detail/movie_detail_screen.dart';
import 'package:movielog/theme/app_theme.dart';

import 'support/fake_tmdb_movie_service.dart';

Widget _app() => MultiProvider(
  providers: [
    Provider<TmdbMovieService>(create: (_) => FakeTmdbMovieService()),
    Provider<GenrePreference>(create: (_) => GenrePreference()),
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
}
