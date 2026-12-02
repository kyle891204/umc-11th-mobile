import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/view_models/edit_profile_view_model.dart';

import 'support/fake_auth.dart';
import 'support/fake_member_services.dart';

void main() {
  test('2~12자 규칙을 요청 전에 검사한다', () async {
    final auth = await signedInAuth();
    final viewModel = EditProfileViewModel(FakeMemberApiService(), auth);
    expect(await viewModel.save('a'), isFalse);
    expect(viewModel.nicknameError, isNotNull);
  });

  test('성공하면 AuthViewModel.member를 바로 교체한다', () async {
    final memberApi = FakeMemberApiService();
    final auth = await signedInAuth(memberApi: memberApi);
    final viewModel = EditProfileViewModel(memberApi, auth);
    expect(await viewModel.save('새닉네임'), isTrue);
    expect(auth.member?.nickname, '새닉네임');
  });

  test('MEMBER409_1은 입력칸 오류로 보여주고 로그아웃하지 않는다', () async {
    final memberApi = FakeMemberApiService();
    final auth = await signedInAuth(memberApi: memberApi);
    memberApi.updateError = commonError(409, 'MEMBER409_1', '이미 사용 중인 닉네임입니다.');
    final viewModel = EditProfileViewModel(memberApi, auth);
    expect(await viewModel.save('중복닉'), isFalse);
    expect(viewModel.nicknameError, '이미 사용 중인 닉네임이에요.');
    expect(auth.status, AuthStatus.signedIn);
  });

  test('네트워크 실패는 Snackbar 문구만 남기고 로그아웃하지 않는다', () async {
    final memberApi = FakeMemberApiService();
    final auth = await signedInAuth(memberApi: memberApi);
    memberApi.updateError = networkError();
    final viewModel = EditProfileViewModel(memberApi, auth);
    expect(await viewModel.save('새닉네임'), isFalse);
    expect(viewModel.message, isNotNull);
    expect(auth.status, AuthStatus.signedIn);
  });

  test('세션 만료(401)는 세션을 정리한다', () async {
    final memberApi = FakeMemberApiService();
    final auth = await signedInAuth(memberApi: memberApi);
    memberApi.updateError = expiredError();
    final viewModel = EditProfileViewModel(memberApi, auth);
    expect(await viewModel.save('새닉네임'), isFalse);
    expect(auth.status, AuthStatus.signedOut);
    expect(auth.sessionExpired, isTrue);
  });
}
