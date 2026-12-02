import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:movielog/screens/sign_up/sign_up_screen.dart';
import 'package:movielog/screens/sign_up/sign_up_validators.dart';
import 'package:movielog/view_models/sign_up_view_model.dart';
import 'package:movielog/widgets/movielog_button.dart';

import 'support/fake_member_services.dart';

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

    test('비밀번호는 8자 이상이고 대·소문자, 숫자, 특수문자를 포함해야 한다', () {
      expect(SignUpValidators.password('Umc123!'), isNotNull);
      expect(SignUpValidators.password('umc12345!'), isNotNull);
      expect(SignUpValidators.password('Umc1234!'), isNull);
    });

    test('닉네임은 12자 이하여야 한다', () {
      expect(SignUpValidators.nickname('가나다라마바사아자차카타'), isNull);
      expect(SignUpValidators.nickname('가나다라마바사아자차카타파'), isNotNull);
    });
  });

  testWidgets('형식이 유효하고 중복 확인과 약관 동의를 마치면 가입 버튼이 활성화된다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider(
          create: (_) => SignUpViewModel(FakeSignUpService()),
          child: const SignUpScreen(),
        ),
      ),
    );

    MovieLogButton submit() =>
        tester.widget(find.widgetWithText(MovieLogButton, '가입하기'));
    expect(submit().onPressed, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '카일');
    await tester.enterText(fields.at(1), 'kyle@movielog.com');
    await tester.enterText(fields.at(2), 'Umc1234!');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(submit().onPressed, isNull, reason: '중복 확인 전에는 비활성');

    await tester.tap(find.widgetWithText(MovieLogButton, '중복 확인').at(0));
    await tester.tap(find.widgetWithText(MovieLogButton, '중복 확인').at(1));
    await tester.pump();

    expect(find.text('사용할 수 있는 닉네임입니다.'), findsOneWidget);
    expect(submit().onPressed, isNotNull);
  });
}
