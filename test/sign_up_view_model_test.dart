import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/data/models/create_member_request.dart';
import 'package:movielog/view_models/sign_up_view_model.dart';
import 'package:movielog/view_models/submit_status.dart';

import 'support/fake_member_services.dart';

void main() {
  test('사용 가능한 닉네임이면 available 상태가 된다', () async {
    final viewModel = SignUpViewModel(FakeSignUpService());
    viewModel.onNicknameChanged('카일');
    await viewModel.checkNickname('카일');
    expect(viewModel.nickname.status, CheckStatus.available);
    expect(viewModel.nickname.errorText, isNull);
  });

  test('중복이면 에러 문구를 표시하고 다시 확인할 수 없다', () async {
    final viewModel = SignUpViewModel(FakeSignUpService(takenValues: {'카일'}));
    viewModel.onNicknameChanged('카일');
    await viewModel.checkNickname('카일');
    expect(viewModel.nickname.status, CheckStatus.duplicated);
    expect(viewModel.nickname.errorText, '이미 사용 중인 닉네임입니다.');
    expect(viewModel.nickname.canCheck, isFalse);
  });

  test('입력을 바꾸면 결과가 무효화되고, 중복이었던 값을 다시 입력하면 재요청 없이 중복이 된다', () async {
    final service = FakeSignUpService(takenValues: {'카일'});
    final viewModel = SignUpViewModel(service);
    viewModel.onNicknameChanged('카일');
    await viewModel.checkNickname('카일');

    viewModel.onNicknameChanged('카일2');
    expect(viewModel.nickname.status, CheckStatus.idle);
    expect(viewModel.nickname.errorText, isNull);
    expect(viewModel.nickname.canCheck, isTrue);

    viewModel.onNicknameChanged(' 카일 ');
    expect(viewModel.nickname.status, CheckStatus.duplicated);
    expect(service.calls, 1);
  });

  test('통신 실패는 중복과 다른 상태와 문구로 표시한다', () async {
    final viewModel = SignUpViewModel(FakeSignUpService()..fail = true);
    viewModel.onEmailChanged('kyle@movielog.com');
    await viewModel.checkEmail('kyle@movielog.com');
    expect(viewModel.email.status, CheckStatus.error);
    expect(viewModel.email.errorText, isNot('이미 사용 중인 이메일입니다.'));
    expect(viewModel.email.canCheck, isTrue);
  });

  test('응답을 기다리는 중 입력이 바뀌면 늦게 온 응답을 무시한다', () async {
    final service = FakeSignUpService(takenValues: {'카일'})..hold = true;
    final viewModel = SignUpViewModel(service);
    viewModel.onNicknameChanged('카일');
    final pending = viewModel.checkNickname('카일');
    expect(viewModel.nickname.status, CheckStatus.checking);

    viewModel.onNicknameChanged('카일이');
    service.releaseAll();
    await pending;

    expect(viewModel.nickname.status, CheckStatus.idle);
  });

  test('닉네임과 이메일 상태는 서로 영향을 주지 않는다', () async {
    final viewModel = SignUpViewModel(
      FakeSignUpService(takenValues: {'taken@movielog.com'}),
    );
    viewModel.onNicknameChanged('카일');
    await viewModel.checkNickname('카일');
    viewModel.onEmailChanged('taken@movielog.com');
    await viewModel.checkEmail('taken@movielog.com');

    expect(viewModel.nickname.status, CheckStatus.available);
    expect(viewModel.email.status, CheckStatus.duplicated);
    expect(viewModel.isChecked, isFalse);
  });

  group('회원가입 제출', () {
    const request = CreateMemberRequest(
      email: ' kyle@movielog.com ',
      password: ' Umc1234! ',
      nickname: '카일',
    );

    test('요청 body는 이메일·닉네임만 trim하고 비밀번호는 그대로 보낸다', () {
      expect(request.toJson(), {
        'email': 'kyle@movielog.com',
        'password': ' Umc1234! ',
        'nickname': '카일',
      });
    });

    test('성공하면 memberId를 보관한다', () async {
      final viewModel = SignUpViewModel(FakeSignUpService());
      await viewModel.submit(request);
      expect(viewModel.submitStatus, SubmitStatus.success);
      expect(viewModel.createdMemberId, 42);
    });

    test('비밀번호 형식 400은 비밀번호 입력칸 오류로 보여준다', () async {
      final service = FakeSignUpService()
        ..signUpError = commonError(
          400,
          'COMMON400',
          '비밀번호는 대문자/소문자/숫자/특수문자를 포함한 8자 이상이어야 합니다.',
        );
      final viewModel = SignUpViewModel(service);
      await viewModel.submit(request);
      expect(viewModel.submitStatus, SubmitStatus.error);
      expect(viewModel.passwordErrorText, contains('비밀번호'));
      expect(viewModel.snackbarMessage, isNull);

      viewModel.onPasswordChanged();
      expect(viewModel.passwordErrorText, isNull);
    });

    test('409는 서버 message를 Snackbar로 보여주고 해당 필드를 중복으로 되돌린다', () async {
      final service = FakeSignUpService()
        ..signUpError = commonError(409, 'COMMON409', '이미 사용 중인 이메일입니다.');
      final viewModel = SignUpViewModel(service);
      viewModel.onEmailChanged('kyle@movielog.com');
      await viewModel.checkEmail('kyle@movielog.com');
      expect(viewModel.email.status, CheckStatus.available);

      await viewModel.submit(request);
      expect(viewModel.snackbarMessage, '이미 사용 중인 이메일입니다.');
      expect(viewModel.passwordErrorText, isNull);
      expect(viewModel.email.status, CheckStatus.duplicated);
    });
  });
}
