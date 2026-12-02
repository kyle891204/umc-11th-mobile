import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:movielog/screens/login/login_screen.dart';
import 'package:movielog/screens/about/about_screen.dart';
import 'package:movielog/screens/favorites/favorites_screen.dart';
import 'package:movielog/screens/movie_detail/movie_detail_screen.dart';
import 'package:movielog/screens/movie_search/movie_search_screen.dart';
import 'package:movielog/screens/my_page/my_page_screen.dart';
import 'package:movielog/widgets/movielog_button.dart';

import 'support/fake_auth.dart';
import 'support/fake_member_services.dart';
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

  testWidgets('영화 목록의 검색 아이콘으로 검색 화면을 열고 제출하면 결과가 나온다', (tester) async {
    await tester.pumpWidget(TestApp(storage: MemoryTokenStorage('saved')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('영화').last);
    await tester.pumpAndSettle();
    expect(find.text('전체'), findsOneWidget);

    await tester.tap(find.byTooltip('영화 검색'));
    await tester.pumpAndSettle();
    expect(find.byType(MovieSearchScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.enterText(find.byType(TextField), '인셉션');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('인셉션 1-0'), findsOneWidget);
  });

  testWidgets('마이페이지 → 내 즐겨찾기 → 상세에서 해제 → 뒤로가면 목록에서 사라진다', (tester) async {
    final favorites = FakeFavoriteApiService([550]);
    await tester.pumpWidget(
      TestApp(storage: MemoryTokenStorage('saved'), favorites: favorites),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('마이'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('내 즐겨찾기'));
    await tester.tap(find.text('내 즐겨찾기'));
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesScreen), findsOneWidget);
    expect(find.text('영화 550'), findsOneWidget);

    await tester.tap(find.text('영화 550'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
    await tester.tap(find.byTooltip('즐겨찾기 해제'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('아직 즐겨찾기한 영화가 없습니다.'), findsOneWidget);
  });

  testWidgets('마이페이지 ⓘ로 앱 정보를 열면 버전과 TMDB 출처가 보인다', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'MovieLog',
      packageName: 'com.makeus.movielog.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    await tester.pumpWidget(TestApp(storage: MemoryTokenStorage('saved')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('마이'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('앱 정보'));
    await tester.pumpAndSettle();

    expect(find.byType(AboutScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('버전 1.0.0 (1)'), findsOneWidget);
    expect(find.text(AboutScreen.tmdbNotice), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MyPageScreen), findsOneWidget);
  });
}

Future<void> _tapLogin(WidgetTester tester) async {
  final button = find.widgetWithText(MovieLogButton, '로그인');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}
