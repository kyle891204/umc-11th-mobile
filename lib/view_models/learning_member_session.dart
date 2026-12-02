import 'package:flutter/foundation.dart';

/// 회원가입 결과의 memberId를 메모리에 보관합니다. (v7 로그인·내 정보 응답에는 memberId가 없습니다.)
/// memberId를 안다고 인증된 것은 아니며, 공개 '유저별 평점 조회'에만 사용합니다.
class LearningMemberSession extends ChangeNotifier {
  int? memberId;
  String? email;
  String? nickname;

  void setMember({required int id, String? email, String? nickname}) {
    memberId = id;
    this.email = email;
    this.nickname = nickname;
    notifyListeners();
  }

  /// 다른 계정으로 로그인했다면 가입 때 받은 memberId를 쓰지 않습니다.
  int? memberIdFor(String? loggedInEmail) {
    if (memberId == null || loggedInEmail == null) return null;
    return email?.trim().toLowerCase() == loggedInEmail.trim().toLowerCase()
        ? memberId
        : null;
  }

  void clear() {
    memberId = null;
    email = null;
    nickname = null;
    notifyListeners();
  }
}
