import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:movielog/core/session/auth_session_bridge.dart';
import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/core/storage/token_storage.dart';
import 'package:movielog/data/services/auth_api_service.dart';
import 'package:movielog/data/services/favorite_api_service.dart';
import 'package:movielog/data/services/member_api_service.dart';
import 'package:movielog/data/services/rating_api_service.dart';
import 'package:movielog/data/services/sign_up_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/preferences/genre_preference.dart';
import 'package:movielog/preferences/login_preference.dart';
import 'package:movielog/router/app_router.dart';
import 'package:movielog/theme/app_theme.dart';
import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/view_models/learning_member_session.dart';
import 'package:movielog/view_models/session_ratings_store.dart';

import 'fake_auth.dart';
import 'fake_member_services.dart';
import 'fake_tmdb_movie_service.dart';

/// 실제 앱과 같은 Provider·Router 구성을 Fake Service로 띄웁니다.
class TestApp extends StatefulWidget {
  const TestApp({
    super.key,
    this.storage,
    this.ratings,
    this.memberFetchError,
    this.favorites,
  });

  final FakeFavoriteApiService? favorites;

  final MemoryTokenStorage? storage;
  final FakeRatingApiService? ratings;

  /// GET me가 이 오류로 실패합니다. (예: 만료된 토큰)
  final DioException? memberFetchError;

  @override
  State<TestApp> createState() => _TestAppState();
}

class _TestAppState extends State<TestApp> {
  late final storage = widget.storage ?? MemoryTokenStorage();
  late final memberApi = FakeMemberApiService()
    ..fetchError = widget.memberFetchError;
  late final auth = AuthViewModel(FakeAuthApiService(), memberApi, storage);
  late final GoRouter router = AppRouter.createRouter(auth);
  late final bridge = AuthSessionBridge(
    authSignals: auth,
    sessionVersion: () => auth.sessionVersion,
    verifiedEmail: () =>
        auth.status == AuthStatus.signedIn ? auth.member?.email : null,
  );

  @override
  void initState() {
    super.initState();
    bridge; // AuthViewModel 알림을 처음부터 듣게 합니다.
    auth.restoreSession();
  }

  @override
  void dispose() {
    router.dispose();
    bridge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<TokenStorage>.value(value: storage),
        Provider<TmdbMovieService>(create: (_) => FakeTmdbMovieService()),
        Provider<GenrePreference>(create: (_) => GenrePreference()),
        Provider<LoginPreference>(create: (_) => LoginPreference()),
        Provider<AuthApiService>(create: (_) => FakeAuthApiService()),
        Provider<SignUpService>(create: (_) => FakeSignUpService()),
        Provider<MemberApiService>.value(value: memberApi),
        Provider<RatingApiService>(
          create: (_) => widget.ratings ?? FakeRatingApiService(const []),
        ),
        ChangeNotifierProvider(create: (_) => LearningMemberSession()),
        ChangeNotifierProvider(create: (_) => SessionRatingsStore()),
        ChangeNotifierProvider<AuthViewModel>.value(value: auth),
        Provider<SessionGuard>.value(value: bridge.guard),
        Provider<FavoriteApiService>(
          create: (_) => widget.favorites ?? FakeFavoriteApiService(),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
  }
}
