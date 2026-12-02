import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/session/session_guard.dart';
import '../data/services/app_info_service.dart';
import '../screens/about/about_screen.dart';
import '../screens/edit_profile/edit_profile_screen.dart';
import '../screens/favorites/favorites_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/login/login_screen.dart';
import '../screens/main/main_screen.dart';
import '../screens/movie_detail/movie_detail_screen.dart';
import '../screens/movie_list/movie_list_screen.dart';
import '../screens/movie_search/movie_search_screen.dart';
import '../screens/my_page/my_page_screen.dart';
import '../screens/my_ratings/my_ratings_screen.dart';
import '../screens/sign_up/sign_up_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../view_models/about_view_model.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/edit_profile_view_model.dart';
import '../view_models/favorite_detail_view_model.dart';
import '../view_models/favorites_view_model.dart';
import '../view_models/learning_member_session.dart';
import '../view_models/movie_detail_view_model.dart';
import '../view_models/movie_home_view_model.dart';
import '../view_models/movie_list_view_model.dart';
import '../view_models/my_ratings_view_model.dart';
import '../view_models/paged_movies_view_model.dart';
import '../view_models/sign_up_view_model.dart';
import '../widgets/movielog_button.dart';

/// 인증 상태만 보고 이동할 경로를 정합니다. 비동기 작업은 하지 않습니다.
String? authRedirect(AuthStatus status, String location) {
  const publicPaths = {'/login', '/register'};
  final atStart = location == '/start';
  final atPublic = publicPaths.contains(location);
  return switch (status) {
    // 토큰 확인 중 또는 확인 실패(재시도): 스플래시 유지
    AuthStatus.initializing ||
    AuthStatus.retryRequired => atStart ? null : '/start',
    // 로그아웃 또는 로그인 요청 중: 공개 화면만 허용
    AuthStatus.signedOut ||
    AuthStatus.authenticating => atPublic ? null : '/login',
    // 로그인됨: 스플래시·로그인·회원가입은 홈으로
    AuthStatus.signedIn => (atStart || atPublic) ? '/home' : null,
  };
}

class AppRouter {
  AppRouter._();

  /// root Navigator. 자식 화면을 NavigationBar 위에 띄울 때 parentNavigatorKey로 사용합니다.
  static final rootNavigatorKey = GlobalKey<NavigatorState>();

  /// refreshListenable에 AuthViewModel을 연결해야 하므로 인스턴스를 받아 한 번만 만듭니다.
  static GoRouter createRouter(AuthViewModel auth) {
    return GoRouter(
      initialLocation: '/start',
      navigatorKey: rootNavigatorKey,
      refreshListenable: auth,
      redirect: (context, state) => authRedirect(auth.status, state.uri.path),
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, state) {
            final auth = context.watch<AuthViewModel>();
            return SplashScreen(
              message: auth.message,
              onRetry: auth.status == AuthStatus.retryRequired
                  ? auth.restoreSession
                  : null,
            );
          },
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) => SignUpViewModel(context.read()),
            child: const SignUpScreen(),
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainScreen(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (context, state) => ChangeNotifierProvider(
                    create: (context) =>
                        MovieHomeViewModel(context.read())..loadPopular(),
                    child: const HomeScreen(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/movies',
                  builder: (context, state) => ChangeNotifierProvider(
                    create: (context) => MovieListViewModel(
                      tmdbApi: context.read(),
                      genrePreference: context.read(),
                    )..start(),
                    child: const MovieListScreen(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/my',
                  builder: (context, state) => const MyPageScreen(),
                  routes: [
                    GoRoute(
                      path: 'ratings',
                      parentNavigatorKey: rootNavigatorKey,
                      builder: (context, state) {
                        final auth = context.read<AuthViewModel>();
                        return ChangeNotifierProvider(
                          create: (context) => MyRatingsViewModel(
                            context.read(),
                            context.read(),
                            auth,
                            context.read(),
                            memberId: context
                                .read<LearningMemberSession>()
                                .memberIdFor(auth.member?.email),
                          )..load(),
                          child: const MyRatingsScreen(),
                        );
                      },
                    ),
                    GoRoute(
                      path: 'about',
                      parentNavigatorKey: rootNavigatorKey,
                      builder: (context, state) => ChangeNotifierProvider(
                        create: (_) => AboutViewModel(AppInfoService())..load(),
                        child: const AboutScreen(),
                      ),
                    ),
                    GoRoute(
                      path: 'favorites',
                      parentNavigatorKey: rootNavigatorKey,
                      builder: (context, state) => _MemberSessionGate(
                        title: '내 즐겨찾기',
                        builder: (context, email, guard, onExpired) =>
                            ChangeNotifierProvider(
                              create: (_) => FavoritesViewModel(
                                favoriteApi: context.read(),
                                tmdbApi: context.read(),
                                sessionGuard: guard,
                                accountId: email,
                                onSessionExpired: onExpired,
                              ),
                              child: const FavoritesScreen(),
                            ),
                      ),
                    ),
                    GoRoute(
                      path: 'profile/edit',
                      parentNavigatorKey: rootNavigatorKey,
                      builder: (context, state) {
                        final auth = context.watch<AuthViewModel>();
                        if (auth.member == null) {
                          return Scaffold(
                            appBar: AppBar(
                              centerTitle: true,
                              title: const Text('프로필 수정'),
                            ),
                            body: Center(
                              child: auth.memberStatus == MemberLoadStatus.error
                                  ? MovieLogButton(
                                      label: '다시 시도',
                                      onPressed: () =>
                                          auth.loadMember(force: true),
                                    )
                                  : const CircularProgressIndicator(),
                            ),
                          );
                        }
                        return ChangeNotifierProvider(
                          create: (context) =>
                              EditProfileViewModel(context.read(), auth),
                          child: const EditProfileScreen(),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        // 검색은 :movieId보다 먼저 등록해야 'search'가 영화 ID로 해석되지 않습니다.
        GoRoute(
          path: '/movies/search',
          builder: (context, state) => ChangeNotifierProvider(
            create: (_) => PagedMoviesViewModel(tmdbApi: context.read()),
            child: const MovieSearchScreen(),
          ),
        ),
        // 상세 화면은 NavigationBar 없이 전체 화면으로 쌓이고, 뒤로 가면 원래 탭으로 돌아갑니다.
        GoRoute(
          path: '/movies/:movieId',
          builder: (context, state) {
            final movieId = int.tryParse(state.pathParameters['movieId']!);
            return _MemberSessionGate(
              title: '',
              builder: (context, email, guard, onExpired) => MultiProvider(
                providers: [
                  ChangeNotifierProvider(
                    create: (context) => MovieDetailViewModel(
                      context.read(),
                      context.read(),
                      context.read(),
                      context.read(),
                      movieId: movieId,
                    )..load(),
                  ),
                  ChangeNotifierProvider(
                    create: (_) => FavoriteDetailViewModel(
                      movieId: movieId ?? 0,
                      favoriteApi: context.read(),
                      sessionGuard: guard,
                      accountId: email,
                      onSessionExpired: onExpired,
                    ),
                  ),
                ],
                child: const MovieDetailScreen(),
              ),
            );
          },
        ),
      ],
    );
  }
}

typedef MemberSessionBuilder = Widget Function(
  BuildContext context,
  String email,
  SessionGuard guard,
  Future<void> Function() onSessionExpired,
);

/// 내 정보(email)가 준비되고 SessionGuard가 같은 계정을 가리킬 때만 사용자별 화면을 만듭니다.
/// 계정이나 세션이 바뀌면 key가 달라져 ViewModel을 새로 만들고, 이전 계정의 데이터가 남지 않습니다.
class _MemberSessionGate extends StatelessWidget {
  const _MemberSessionGate({required this.title, required this.builder});

  final String title;
  final MemberSessionBuilder builder;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final guard = context.read<SessionGuard>();
    final member = auth.member;
    if (member == null || guard.accountId != member.email) {
      return Scaffold(
        appBar: AppBar(centerTitle: true, title: Text(title)),
        body: Center(
          child: auth.memberStatus == MemberLoadStatus.error
              ? MovieLogButton(
                  label: '내 정보 다시 조회',
                  onPressed: () => auth.loadMember(force: true),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    final version = auth.sessionVersion;
    return KeyedSubtree(
      key: ValueKey('${member.email}:${guard.generation}'),
      child: builder(
        context,
        member.email,
        guard,
        () => auth.expireSession(version: version),
      ),
    );
  }
}
