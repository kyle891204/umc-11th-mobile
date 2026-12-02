import 'package:dio/dio.dart';

import '../models/check_result.dart';
import '../models/common_response.dart';
import '../models/create_member_request.dart';
import '../models/sign_up_result.dart';

/// 6주차 MemberCheckService에 회원가입 POST를 더한 Service (v6)
class SignUpService {
  SignUpService(this._dio);

  final Dio _dio;

  /// 성공 응답은 직접 객체, 오류 응답은 공통 형식입니다.
  Future<bool> checkNickname(String nickname) async {
    final encoded = Uri.encodeComponent(nickname.trim());
    final response = await _dio.get<Map<String, dynamic>>(
      '/v7/members/nickname/$encoded',
    );
    return CheckResult.fromJson(response.data!).available;
  }

  Future<bool> checkEmail(String email) async {
    final encoded = Uri.encodeComponent(email.trim());
    final response = await _dio.get<Map<String, dynamic>>(
      '/v7/members/email/$encoded',
    );
    return CheckResult.fromJson(response.data!).available;
  }

  Future<CommonResponse<SignUpResult>> signUp(
    CreateMemberRequest request,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/v7/members',
      data: request.toJson(),
    );
    return CommonResponse.fromJson(
      response.data!,
      (value) => SignUpResult.fromJson(value! as Map<String, dynamic>),
    );
  }
}

/// 400·409 message는 이미 사용자에게 보여줄 수 있는 문장이므로 그대로 사용합니다.
String writeSignUpErrorMessage(DioException error) {
  return CommonResponse.tryParseError(error.response?.data)?.message ??
      '회원가입에 실패했습니다. 잠시 후 다시 시도해 주세요.';
}
