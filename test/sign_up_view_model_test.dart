import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/view_models/sign_up_view_model.dart';

import 'support/fake_member_services.dart';

void main() {
  test('사용 가능한 닉네임이면 available 상태가 된다', () async {
    final viewModel = SignUpViewModel(FakeMemberCheckService());
    viewModel.onNicknameChanged('카일');
    await viewModel.checkNickname('카일');
    expect(viewModel.nickname.status, CheckStatus.available);
    expect(viewModel.nickname.errorText, isNull);
  });

  test('중복이면 에러 문구를 표시하고 다시 확인할 수 없다', () async {
    final viewModel = SignUpViewModel(
      FakeMemberCheckService(takenValues: {'카일'}),
    );
    viewModel.onNicknameChanged('카일');
    await viewModel.checkNickname('카일');
    expect(viewModel.nickname.status, CheckStatus.duplicated);
    expect(viewModel.nickname.errorText, '이미 사용 중인 닉네임입니다.');
    expect(viewModel.nickname.canCheck, isFalse);
  });

  test('입력을 바꾸면 결과가 무효화되고, 중복이었던 값을 다시 입력하면 재요청 없이 중복이 된다', () async {
    final service = FakeMemberCheckService(takenValues: {'카일'});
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
    final viewModel = SignUpViewModel(FakeMemberCheckService()..fail = true);
    viewModel.onEmailChanged('kyle@movielog.com');
    await viewModel.checkEmail('kyle@movielog.com');
    expect(viewModel.email.status, CheckStatus.error);
    expect(viewModel.email.errorText, isNot('이미 사용 중인 이메일입니다.'));
    expect(viewModel.email.canCheck, isTrue);
  });

  test('응답을 기다리는 중 입력이 바뀌면 늦게 온 응답을 무시한다', () async {
    final service = FakeMemberCheckService(takenValues: {'카일'})..hold = true;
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
      FakeMemberCheckService(takenValues: {'taken@movielog.com'}),
    );
    viewModel.onNicknameChanged('카일');
    await viewModel.checkNickname('카일');
    viewModel.onEmailChanged('taken@movielog.com');
    await viewModel.checkEmail('taken@movielog.com');

    expect(viewModel.nickname.status, CheckStatus.available);
    expect(viewModel.email.status, CheckStatus.duplicated);
    expect(viewModel.isChecked, isFalse);
  });
}
