import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/screens/sign_up/sign_up_screen.dart';
import 'package:movielog/screens/sign_up/sign_up_validators.dart';

void main() {
  group('SignUpValidators', () {
    test('닉네임은 두 글자 이상이어야 한다', () {
      expect(SignUpValidators.nickname(''), isNotNull);
      expect(SignUpValidators.nickname('a'), isNotNull);
      expect(SignUpValidators.nickname('카일'), isNull);
    });

    test('이메일 형식을 검사한다', () {
      expect(SignUpValidators.email('kyle'), isNotNull);
      expect(SignUpValidators.email('kyle@movielog.com'), isNull);
    });

    test('비밀번호는 8자 이상이어야 한다', () {
      expect(SignUpValidators.password('1234567'), isNotNull);
      expect(SignUpValidators.password('12345678'), isNull);
    });
  });

  testWidgets('모든 입력이 유효하고 약관에 동의하면 가입 버튼이 활성화된다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignUpScreen()));

    FilledButton button() => tester.widget(find.byType(FilledButton));
    expect(button().onPressed, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '카일');
    await tester.enterText(fields.at(1), 'kyle@movielog.com');
    await tester.enterText(fields.at(2), 'password1');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    expect(button().onPressed, isNotNull);
  });
}
