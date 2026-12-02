import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// 보호 요청에만 MovieLog JWT를 붙입니다. TMDB 요청에는 절대 붙이지 않습니다.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage);

  final TokenStorage _storage;

  static bool isProtected(RequestOptions options) {
    if (options.uri.host != 'workbook.devnoco.com') return false;
    final path = options.uri.path;
    return path == '/v7/members/me' ||
        path == '/v7/ratings' ||
        path.startsWith('/v7/ratings/');
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!isProtected(options)) {
      handler.next(options);
      return;
    }
    options.headers.remove('Authorization'); // 이전 요청의 토큰을 재사용하지 않습니다.
    try {
      final token = await _storage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    } catch (_) {
      // 서버 401과 기기 저장소 실패는 다른 오류입니다.
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: StateError('인증 저장소를 읽지 못했습니다.'),
        ),
      );
    }
  }
}
