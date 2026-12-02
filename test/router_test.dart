import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:movielog/screens/login/login_screen.dart';
import 'package:movielog/screens/movie_detail/movie_detail_screen.dart';
import 'package:movielog/screens/my_page/my_page_screen.dart';
import 'package:movielog/widgets/movielog_button.dart';

import 'support/fake_auth.dart';
import 'support/test_app.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('저장된 토큰이 없으면 로그인 화면, 로그인하면 홈으로 이동한다', (tester) async {
    await tester.pumpWidget(const TestApp());
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'kyle@movielog.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Umc1234!');
    await _tapLogin(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('지금 가장 인기 있는 영화'), findsOneWidget);
  });

  testWidgets('비밀번호가 틀리면 로그인 화면에 남아 오류를 보여준다', (tester) async {
    await tester.pumpWidget(const TestApp());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'kyle@movielog.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong');
    await _tapLogin(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('이메일 또는 비밀번호를 확인해 주세요.'), findsOneWidget);
  });

  testWidgets('토큰이 유효하면 홈으로 복원되고, 마이페이지에서 내 정보와 로그아웃을 쓸 수 있다', (tester) async {
    final storage = MemoryTokenStorage('saved');
    await tester.pumpWidget(TestApp(storage: storage));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('마이'));
    await tester.pumpAndSettle();
    expect(find.byType(MyPageScreen), findsOneWidget);
    expect(find.text('2026.10.10 가입'), findsOneWidget);

    await tester.tap(find.text('내가 등록한 평점'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('로그아웃').last);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(storage.token, isNull);
    expect(find.text('로그인이 만료됐어요. 다시 로그인해 주세요.'), findsNothing);
  });

  testWidgets('만료된 토큰이면 로그인 화면에서 만료 안내를 한 번 보여준다', (tester) async {
    final storage = MemoryTokenStorage('expired');
    await tester.pumpWidget(
      TestApp(storage: storage, memberFetchError: expiredError()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('로그인이 만료됐어요. 다시 로그인해 주세요.'), findsOneWidget);
  });

  testWidgets('영화 상세는 TMDB id로 열린다', (tester) async {
    await tester.pumpWidget(TestApp(storage: MemoryTokenStorage('saved')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('영화 1').first);
    await tester.pumpAndSettle();
    expect(find.byType(MovieDetailScreen), findsOneWidget);
    expect(find.text('평점 남기기'), findsOneWidget);
  });
}

Future<void> _tapLogin(WidgetTester tester) async {
  final button = find.widgetWithText(MovieLogButton, '로그인');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}
