import 'package:dio/dio.dart';

/// 서버 오류 응답에서 code를 꺼냅니다. (예: AUTH401_2, RATING409_1)
String? apiErrorCode(DioException error) {
  final data = error.response?.data;
  if (data is! Map) return null;
  final code = data['code'];
  return code is String ? code : null;
}

String? apiErrorMessage(DioException error) {
  final data = error.response?.data;
  if (data is! Map) return null;
  final message = data['message'];
  return message is String ? message : null;
}

/// 보호 요청의 토큰 없음·무효·만료. 로그인 실패(AUTH401_1)는 포함하지 않습니다.
bool isSessionExpiredError(DioException error) {
  final code = apiErrorCode(error);
  return code == 'AUTH401_2' || code == 'AUTH401_3' || code == 'AUTH401_4';
}
