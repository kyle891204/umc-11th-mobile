import 'dart:async';

import 'package:dio/dio.dart';

import 'package:movielog/data/models/rating_dto.dart';
import 'package:movielog/data/models/common_response.dart';
import 'package:movielog/data/models/create_member_request.dart';
import 'package:movielog/data/models/rating_request.dart';
import 'package:movielog/data/models/sign_up_result.dart';
import 'package:movielog/data/services/sign_up_service.dart';
import 'package:movielog/data/services/rating_api_service.dart';

import 'fake_tmdb_movie_service.dart';

/// takenValues에 있는 값은 중복으로 응답합니다. hold가 true면 complete 전까지 응답을 미룹니다.
class FakeSignUpService extends SignUpService {
  FakeSignUpService({this.takenValues = const {}}) : super(Dio());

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

  /// signUpError가 있으면 그 오류를, 없으면 memberId 42로 가입에 성공합니다.
  DioException? signUpError;
  CreateMemberRequest? lastRequest;

  @override
  Future<CommonResponse<SignUpResult>> signUp(
    CreateMemberRequest request,
  ) async {
    lastRequest = request;
    final error = signUpError;
    if (error != null) throw error;
    return CommonResponse(
      isSuccess: true,
      code: 'COMMON201',
      message: '회원가입에 성공했습니다.',
      result: SignUpResult(
        memberId: 42,
        email: request.email,
        nickname: request.nickname.trim(),
      ),
    );
  }
}

DioException commonError(int statusCode, String code, String message) {
  final options = RequestOptions(path: '/');
  return DioException(
    requestOptions: options,
    response: Response(
      requestOptions: options,
      statusCode: statusCode,
      data: {
        'isSuccess': false,
        'code': code,
        'message': message,
        'result': null,
      },
    ),
  );
}

/// 메모리 안의 목록으로 동작하는 평점 Service
class FakeRatingApiService extends RatingApiService {
  FakeRatingApiService(List<RatingDto> ratings)
    : ratings = [...ratings],
      super(Dio());

  final List<RatingDto> ratings;
  int? failStatus;

  /// 이 ratingId들은 삭제·수정 시 403으로 실패합니다.
  final Set<int> forbiddenIds = {};
  final createdRequests = <CreateRatingRequest>[];
  DioException? createError;

  @override
  Future<List<RatingDto>> fetchMyRatings(int memberId) async {
    final status = failStatus;
    if (status != null) throw fakeDioError(status);
    return [...ratings];
  }

  @override
  Future<void> createRating({
    required int memberId,
    required CreateRatingRequest request,
  }) async {
    final error = createError;
    if (error != null) throw error;
    createdRequests.add(request);
    ratings.add(
      fakeRating(
        ratings.length + 100,
        request.movieId,
        comment: request.comment,
      ),
    );
  }

  @override
  Future<void> updateRating({
    required int memberId,
    required int ratingId,
    required UpdateRatingRequest request,
  }) async {
    if (forbiddenIds.contains(ratingId)) {
      throw commonError(403, 'COMMON403', '본인이 작성한 평점만 수정하거나 삭제할 수 있습니다.');
    }
    final index = ratings.indexWhere((rating) => rating.ratingId == ratingId);
    final old = ratings[index];
    ratings[index] = RatingDto(
      ratingId: ratingId,
      movieId: old.movieId,
      score: request.score,
      comment: request.comment,
      createdAt: old.createdAt,
    );
  }

  @override
  Future<void> deleteRating({
    required int memberId,
    required int ratingId,
  }) async {
    if (forbiddenIds.contains(ratingId)) {
      throw commonError(403, 'COMMON403', '본인이 작성한 평점만 수정하거나 삭제할 수 있습니다.');
    }
    ratings.removeWhere((rating) => rating.ratingId == ratingId);
  }
}

RatingDto fakeRating(int ratingId, int movieId, {String? comment}) => RatingDto(
  ratingId: ratingId,
  movieId: movieId,
  score: 4,
  comment: comment,
  createdAt: DateTime.utc(2026, 9, 6),
);
