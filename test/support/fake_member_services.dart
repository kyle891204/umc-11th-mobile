import 'dart:async';

import 'package:dio/dio.dart';

import 'package:movielog/data/models/rating_dto.dart';
import 'package:movielog/data/services/member_check_service.dart';
import 'package:movielog/data/services/rating_api_service.dart';

import 'fake_tmdb_movie_service.dart';

/// takenValues에 있는 값은 중복으로 응답합니다. hold가 true면 complete 전까지 응답을 미룹니다.
class FakeMemberCheckService extends MemberCheckService {
  FakeMemberCheckService({this.takenValues = const {}}) : super(Dio());

  final Set<String> takenValues;
  int calls = 0;
  bool fail = false;
  bool hold = false;
  final _pending = <Completer<void>>[];

  void releaseAll() {
    for (final completer in _pending) {
      completer.complete();
    }
    _pending.clear();
  }

  Future<bool> _answer(String value) async {
    calls++;
    if (hold) {
      final completer = Completer<void>();
      _pending.add(completer);
      await completer.future;
    }
    if (fail) throw fakeDioError();
    return !takenValues.contains(value);
  }

  @override
  Future<bool> checkNickname(String nickname) => _answer(nickname.trim());

  @override
  Future<bool> checkEmail(String email) => _answer(email.trim());
}

class FakeRatingApiService extends RatingApiService {
  FakeRatingApiService(this.ratings) : super(Dio());

  final List<RatingDto> ratings;
  int? failStatus;

  @override
  Future<List<RatingDto>> fetchMyRatings(int memberId) async {
    final status = failStatus;
    if (status != null) throw fakeDioError(status);
    return ratings;
  }
}

RatingDto fakeRating(int ratingId, int movieId, {String? comment}) => RatingDto(
  ratingId: ratingId,
  movieId: movieId,
  score: 4,
  comment: comment,
  createdAt: DateTime.utc(2026, 9, 6),
);
