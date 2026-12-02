import 'package:flutter/foundation.dart';

import '../data/models/rating_dto.dart';

/// v7에는 토큰 기반 '내 평점 목록 GET'이 없습니다.
/// 그래서 이번 로그인 세션에서 등록한 평점(POST result)을 메모리에 모아 수정·삭제 대상으로 씁니다.
/// 로그아웃하면 비웁니다.
class SessionRatingsStore extends ChangeNotifier {
  final Map<int, RatingDto> _byId = {};

  List<RatingDto> get ratings =>
      _byId.values.toList()..sort((a, b) => b.ratingId.compareTo(a.ratingId));

  void upsert(RatingDto rating) {
    _byId[rating.ratingId] = rating;
    notifyListeners();
  }

  void remove(int ratingId) {
    if (_byId.remove(ratingId) != null) notifyListeners();
  }

  void clear() {
    if (_byId.isEmpty) return;
    _byId.clear();
    notifyListeners();
  }
}
