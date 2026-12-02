import 'package:flutter/foundation.dart';

/// 회원가입 결과의 memberId를 메모리에 보관하는 학습용 세션.
/// memberId를 안다고 인증된 것은 아니며, 앱을 재시작하면 사라집니다. (JWT 주차에 토큰으로 전환)
class LearningMemberSession extends ChangeNotifier {
  int? memberId;
  String? nickname;

  void setMember({required int id, String? nickname}) {
    memberId = id;
    this.nickname = nickname;
    notifyListeners();
  }

  void clear() {
    memberId = null;
    nickname = null;
    notifyListeners();
  }
}
