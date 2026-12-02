import 'package:dio/dio.dart';

import 'package:movielog/core/storage/token_storage.dart';
import 'package:movielog/data/models/login_models.dart';
import 'package:movielog/data/models/member_info.dart';
import 'package:movielog/data/services/auth_api_service.dart';
import 'package:movielog/data/services/member_api_service.dart';
import 'package:movielog/view_models/auth_view_model.dart';

import 'fake_member_services.dart';

class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this.token]);

  String? token;
  bool failRead = false;

  @override
  Future<void> saveAccessToken(String token) async => this.token = token;

  @override
  Future<String?> readAccessToken() async {
    if (failRead) throw StateError('read failed');
    return token;
  }

  @override
  Future<void> deleteAccessToken() async => token = null;
}

/// 비밀번호가 Umc1234!이면 로그인에 성공합니다.
class FakeAuthApiService extends AuthApiService {
  FakeAuthApiService() : super(Dio());

  DioException? error;

  @override
  Future<LoginResult> login(LoginRequest request) async {
    final error = this.error;
    if (error != null) throw error;
    if (request.password != 'Umc1234!') {
      throw commonError(401, 'AUTH401_1', '이메일 또는 비밀번호가 올바르지 않습니다.');
    }
    return const LoginResult(nickname: '카일', accessToken: 'token-1');
  }
}

class FakeMemberApiService extends MemberApiService {
  FakeMemberApiService() : super(Dio());

  MemberInfo member = MemberInfo(
    email: 'kyle@movielog.com',
    nickname: '카일',
    createdAt: DateTime.utc(2026, 10, 10),
  );
  DioException? fetchError;
  DioException? updateError;
  int fetchCalls = 0;

  @override
  Future<MemberInfo> fetchMe() async {
    fetchCalls++;
    final error = fetchError;
    if (error != null) throw error;
    return member;
  }

  @override
  Future<MemberInfo> updateNickname(String nickname) async {
    final error = updateError;
    if (error != null) throw error;
    return member = MemberInfo(
      email: member.email,
      nickname: nickname,
      createdAt: member.createdAt,
    );
  }
}

DioException expiredError() => commonError(401, 'AUTH401_4', '만료된 토큰입니다.');

DioException networkError() => DioException(
  requestOptions: RequestOptions(path: '/'),
  type: DioExceptionType.connectionError,
);

/// 로그인까지 마친 AuthViewModel
Future<AuthViewModel> signedInAuth({
  FakeMemberApiService? memberApi,
  MemoryTokenStorage? storage,
}) async {
  final auth = AuthViewModel(
    FakeAuthApiService(),
    memberApi ?? FakeMemberApiService(),
    storage ?? MemoryTokenStorage(),
  );
  await auth.login('kyle@movielog.com', 'Umc1234!');
  await auth.loadMember();
  return auth;
}
