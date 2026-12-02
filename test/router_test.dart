import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/data/mock_movies.dart';
import 'package:movielog/screens/movie_list/movie_list_screen.dart';
import 'package:movielog/main.dart';
import 'package:movielog/router/app_router.dart';

void main() {
  test('findMovieById는 같은 ID의 Mock Movie를 찾는다', () {
    expect(findMovieById(1)?.title, '별빛 아래 우리');
    expect(findMovieById(999), isNull);
  });

  test('장르 Query Parameter를 Set으로 변환한다', () {
    expect(MovieListScreen.parseGenres('드라마,SF'), {'드라마', 'SF'});
    expect(MovieListScreen.parseGenres(null), isEmpty);
  });

  testWidgets('시작하기를 누르면 회원가입 화면으로 이동한다', (tester) async {
    await tester.pumpWidget(const MovieLogApp());
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('회원가입'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('/movies/:movieId 경로는 상세 화면을, /movies는 목록을 보여준다', (tester) async {
    await tester.pumpWidget(const MovieLogApp());
    AppRouter.router.go('/movies');
    await tester.pumpAndSettle();
    expect(find.byType(MovieListScreen), findsOneWidget);

    AppRouter.router.push('/movies/2');
    await tester.pumpAndSettle();
    expect(find.text('우주의 끝에서'), findsWidgets);
    expect(find.text('평점 남기기'), findsOneWidget);
  });
}
