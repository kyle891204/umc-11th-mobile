import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../screens/edit_profile/edit_profile_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/login/login_screen.dart';
import '../screens/main/main_screen.dart';
import '../screens/movie_detail/movie_detail_screen.dart';
import '../screens/movie_list/movie_list_screen.dart';
import '../screens/my_page/my_page_screen.dart';
import '../screens/my_ratings/my_ratings_screen.dart';
import '../screens/sign_up/sign_up_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/edit_profile_view_model.dart';
import '../view_models/learning_member_session.dart';
import '../view_models/movie_detail_view_model.dart';
import '../view_models/movie_home_view_model.dart';
import '../view_models/movie_list_view_model.dart';
import '../view_models/my_ratings_view_model.dart';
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
                      context.read(),
                      genrePreference: context.read(),
                    )..loadInitial(),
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
        // 상세 화면은 NavigationBar 없이 전체 화면으로 쌓이고, 뒤로 가면 원래 탭으로 돌아갑니다.
        GoRoute(
          path: '/movies/:movieId',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) => MovieDetailViewModel(
              context.read(),
              context.read(),
              context.read(),
              context.read(),
              movieId: int.tryParse(state.pathParameters['movieId']!),
            )..load(),
            child: const MovieDetailScreen(),
          ),
        ),
      ],
    );
  }
}
