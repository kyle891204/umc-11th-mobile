import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/network/movie_log_client.dart';
import '../core/session/auth_session_bridge.dart';
import '../core/session/session_guard.dart';
import '../core/network/tmdb_client.dart';
import '../core/storage/token_storage.dart';
import '../data/services/auth_api_service.dart';
import '../data/services/favorite_api_service.dart';
import '../data/services/member_api_service.dart';
import '../data/services/rating_api_service.dart';
import '../data/services/sign_up_service.dart';
import '../data/services/tmdb_movie_service.dart';
import '../preferences/genre_preference.dart';
import '../preferences/login_preference.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/learning_member_session.dart';
import '../view_models/session_ratings_store.dart';

class MovieLogApp extends StatelessWidget {
  const MovieLogApp({super.key, this.tokenStorage});

  final TokenStorage? tokenStorage;

  @override
  Widget build(BuildContext context) {
    final storage =
        tokenStorage ?? SecureTokenStorage(const FlutterSecureStorage());
    final publicClient = createMovieLogClient(); // Interceptor 없음
    final authClient = createAuthMovieLogClient(storage); // JWT Interceptor 등록

    return MultiProvider(
      providers: [
        Provider<TokenStorage>.value(value: storage),
        // TMDB Client와 MovieLog Client는 인증 방식이 달라 절대 합치지 않습니다.
        Provider<TmdbMovieService>(
          create: (_) => TmdbMovieService(createTmdbClient()),
        ),
        Provider<GenrePreference>(create: (_) => GenrePreference()),
        Provider<LoginPreference>(create: (_) => LoginPreference()),
        Provider<AuthApiService>(create: (_) => AuthApiService(publicClient)),
        Provider<SignUpService>(create: (_) => SignUpService(publicClient)),
        Provider<MemberApiService>(create: (_) => MemberApiService(authClient)),
        Provider<RatingApiService>(
          create: (_) => RatingApiService(publicClient, authClient),
        ),
        Provider<FavoriteApiService>(
          create: (_) => FavoriteApiService(authClient),
        ),
        ChangeNotifierProvider<LearningMemberSession>(
          create: (_) => LearningMemberSession(),
        ),
        ChangeNotifierProvider<SessionRatingsStore>(
          create: (_) => SessionRatingsStore(),
        ),
        ChangeNotifierProvider<AuthViewModel>(
          create: (context) =>
              AuthViewModel(context.read(), context.read(), context.read()),
        ),
        // AuthViewModel의 세션 변화를 SessionGuard에 전달합니다. 처음부터 듣도록 lazy: false로 만듭니다.
        Provider<AuthSessionBridge>(
          lazy: false,
          create: (context) {
            final auth = context.read<AuthViewModel>();
            return AuthSessionBridge(
              authSignals: auth,
              sessionVersion: () => auth.sessionVersion,
              verifiedEmail: () => auth.status == AuthStatus.signedIn
                  ? auth.member?.email
                  : null,
            );
          },
          dispose: (_, bridge) => bridge.dispose(),
        ),
        Provider<SessionGuard>(
          create: (context) => context.read<AuthSessionBridge>().guard,
        ),
      ],
      child: const _MovieLogRouterApp(),
    );
  }
}

/// GoRouter는 앱이 살아 있는 동안 한 번만 만듭니다. build에서 만들면 현재 위치가 초기화됩니다.
class _MovieLogRouterApp extends StatefulWidget {
  const _MovieLogRouterApp();

  @override
  State<_MovieLogRouterApp> createState() => _MovieLogRouterAppState();
}

class _MovieLogRouterAppState extends State<_MovieLogRouterApp> {
  late final GoRouter _router;
  late final AuthViewModel _auth;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthViewModel>();
    _router = AppRouter.createRouter(_auth);
    _auth.addListener(_clearSessionDataOnSignOut);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _auth.restoreSession();
    });
  }

  /// 로그아웃·만료 시 이전 사용자의 세션 평점 기록이 남지 않게 비웁니다.
  void _clearSessionDataOnSignOut() {
    if (_auth.status == AuthStatus.signedOut) {
      context.read<SessionRatingsStore>().clear();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_clearSessionDataOnSignOut);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MovieLog',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}
