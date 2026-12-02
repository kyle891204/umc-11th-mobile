import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/core/network/auth_interceptor.dart';
import 'package:movielog/router/app_router.dart';
import 'package:movielog/view_models/auth_view_model.dart';

import 'support/fake_auth.dart';

void main() {
  group('세션 복원', () {
    test('저장된 토큰이 없으면 signedOut', () async {
      final auth = AuthViewModel(
        FakeAuthApiService(),
        FakeMemberApiService(),
        MemoryTokenStorage(),
      );
      await auth.restoreSession();
      expect(auth.status, AuthStatus.signedOut);
    });

    test('토큰이 있으면 GET me로 검증한 뒤에만 signedIn', () async {
      final memberApi = FakeMemberApiService();
      final auth = AuthViewModel(
        FakeAuthApiService(),
        memberApi,
        MemoryTokenStorage('saved'),
      );
      await auth.restoreSession();
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.member?.nickname, '카일');
      expect(memberApi.fetchCalls, 1);
    });

    test('만료된 토큰이면 토큰을 지우고 만료 안내 플래그를 켠다', () async {
      final storage = MemoryTokenStorage('expired');
      final memberApi = FakeMemberApiService()..fetchError = expiredError();
      final auth = AuthViewModel(FakeAuthApiService(), memberApi, storage);
      await auth.restoreSession();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.sessionExpired, isTrue);
      expect(storage.token, isNull);
    });

    test('네트워크 실패는 토큰을 지우지 않고 재시도 상태가 된다', () async {
      final storage = MemoryTokenStorage('saved');
      final memberApi = FakeMemberApiService()..fetchError = networkError();
      final auth = AuthViewModel(FakeAuthApiService(), memberApi, storage);
      await auth.restoreSession();
      expect(auth.status, AuthStatus.retryRequired);
      expect(storage.token, 'saved');
    });
  });

  group('로그인·로그아웃', () {
    test('로그인에 성공하면 토큰을 저장하고 signedIn', () async {
      final storage = MemoryTokenStorage();
      final auth = AuthViewModel(
        FakeAuthApiService(),
        FakeMemberApiService(),
        storage,
      );
      await auth.login('kyle@movielog.com', 'Umc1234!');
      expect(auth.status, AuthStatus.signedIn);
      expect(storage.token, 'token-1');
    });

    test('AUTH401_1은 Form 오류이며 만료 안내를 켜지 않는다', () async {
      final auth = AuthViewModel(
        FakeAuthApiService(),
        FakeMemberApiService(),
        MemoryTokenStorage(),
      );
      await auth.login('kyle@movielog.com', 'wrong');
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.message, '이메일 또는 비밀번호를 확인해 주세요.');
      expect(auth.sessionExpired, isFalse);
    });

    test('직접 로그아웃은 토큰과 내 정보를 지우지만 만료 안내는 켜지 않는다', () async {
      final storage = MemoryTokenStorage();
      final auth = await signedInAuth(storage: storage);
      await auth.logout();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.member, isNull);
      expect(storage.token, isNull);
      expect(auth.sessionExpired, isFalse);
    });

    test('이전 세션에서 늦게 도착한 401은 새 세션을 지우지 않는다', () async {
      final auth = await signedInAuth();
      final oldVersion = auth.sessionVersion;
      await auth.logout();
      await auth.login('kyle@movielog.com', 'Umc1234!');

      await auth.expireSession(version: oldVersion);
      expect(auth.status, AuthStatus.signedIn);
    });

    test('내 정보 조회 네트워크 실패는 로그아웃하지 않는다', () async {
      final memberApi = FakeMemberApiService()..fetchError = networkError();
      final auth = AuthViewModel(
        FakeAuthApiService(),
        memberApi,
        MemoryTokenStorage(),
      );
      await auth.login('kyle@movielog.com', 'Umc1234!');
      await auth.loadMember();
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.memberStatus, MemberLoadStatus.error);
    });
  });

  group('authRedirect', () {
    test('상태별로 허용되는 경로가 다르다', () {
      expect(authRedirect(AuthStatus.initializing, '/home'), '/start');
      expect(authRedirect(AuthStatus.retryRequired, '/start'), isNull);
      expect(authRedirect(AuthStatus.signedOut, '/my'), '/login');
      expect(authRedirect(AuthStatus.signedOut, '/register'), isNull);
      expect(authRedirect(AuthStatus.signedIn, '/login'), '/home');
      expect(authRedirect(AuthStatus.signedIn, '/movies/550'), isNull);
    });
  });

  group('AuthInterceptor', () {
    bool protectedPath(String url, [String method = 'GET']) =>
        AuthInterceptor.isProtected(RequestOptions(path: url, method: method));

    test('MovieLog 보호 경로에만 토큰을 붙인다', () {
      expect(
        protectedPath('https://workbook.devnoco.com/v8/members/me'),
        isTrue,
      );
      expect(
        protectedPath('https://workbook.devnoco.com/v8/ratings/3'),
        isTrue,
      );
      expect(
        protectedPath('https://workbook.devnoco.com/v8/auth/login'),
        isFalse,
      );
      expect(
        protectedPath('https://workbook.devnoco.com/v8/members/1/ratings'),
        isFalse,
      );
      expect(protectedPath('https://api.themoviedb.org/3/v8/ratings'), isFalse);
      expect(
        protectedPath('https://workbook.devnoco.com/v8/favorites', 'POST'),
        isTrue,
      );
      expect(
        protectedPath(
          'https://workbook.devnoco.com/v8/favorites/550',
          'DELETE',
        ),
        isTrue,
      );
      expect(
        protectedPath('https://workbook.devnoco.com/v8/favorites/0'),
        isFalse,
      );
    });

    test('보호 요청에 저장된 토큰을 Bearer로 붙인다', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://workbook.devnoco.com'))
        ..interceptors.add(AuthInterceptor(MemoryTokenStorage('abc')))
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) => handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: options.headers['Authorization'],
              ),
            ),
          ),
        );
      final protected = await dio.get<Object?>('/v8/members/me');
      final public = await dio.get<Object?>('/v8/members/nickname/kyle');
      expect(protected.data, 'Bearer abc');
      expect(public.data, isNull);
    });
  });
}
