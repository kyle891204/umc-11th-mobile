import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../screens/home/home_screen.dart';
import '../screens/main/main_screen.dart';
import '../screens/movie_detail/movie_detail_screen.dart';
import '../screens/movie_list/movie_list_screen.dart';
import '../screens/my_page/my_page_screen.dart';
import '../screens/my_ratings/my_ratings_screen.dart';
import '../screens/sign_up/sign_up_screen.dart';
import '../screens/start/start_screen.dart';
import '../view_models/learning_member_session.dart';
import '../view_models/movie_detail_view_model.dart';
import '../view_models/movie_home_view_model.dart';
import '../view_models/movie_list_view_model.dart';
import '../view_models/my_ratings_view_model.dart';
import '../view_models/sign_up_view_model.dart';

class AppRouter {
  AppRouter._();

  /// root Navigator. 자식 화면을 NavigationBar 위에 띄울 때 parentNavigatorKey로 사용합니다.
  static final rootNavigatorKey = GlobalKey<NavigatorState>();

  static final router = GoRouter(
    initialLocation: '/start',
    navigatorKey: rootNavigatorKey,
    routes: [
      GoRoute(path: '/start', builder: (context, state) => const StartScreen()),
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
                    path: 'ratings', // 최종 경로: /my/ratings
                    // root Navigator 위에 표시해 하단 NavigationBar를 가립니다.
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final memberId = context
                          .read<LearningMemberSession>()
                          .memberId;
                      if (memberId == null) {
                        return const _SignUpRequiredScreen();
                      }
                      return ChangeNotifierProvider(
                        create: (context) => MyRatingsViewModel(
                          context.read(),
                          context.read(),
                          memberId,
                        )..load(),
                        child: const MyRatingsScreen(),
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
            movieId: int.tryParse(state.pathParameters['movieId']!),
            memberId: context.read<LearningMemberSession>().memberId,
          )..load(),
          child: const MovieDetailScreen(),
        ),
      ),
    ],
  );
}

class _SignUpRequiredScreen extends StatelessWidget {
  const _SignUpRequiredScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const Text('내가 등록한 평점')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('학습용 회원가입이 필요합니다.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go('/register'),
              child: const Text('회원가입하러 가기'),
            ),
          ],
        ),
      ),
    );
  }
}
