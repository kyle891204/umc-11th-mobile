import 'package:dio/dio.dart';

import '../../core/network/api_error.dart';
import '../models/common_response.dart';
import '../models/rating_dto.dart';
import '../models/rating_request.dart';

RatingDto parseRatingResult(Object? data) {
  if (data is! Map<String, dynamic>) throw StateError('평점 응답 형식이 올바르지 않습니다.');
  final rating = CommonResponse.fromJson(
    data,
    (value) => RatingDto.fromJson(value! as Map<String, dynamic>),
  ).result;
  if (rating == null) throw StateError('평점 result가 없습니다.');
  return rating;
}

List<RatingDto> parseRatingList(Object? data) {
  if (data is! List) throw StateError('평점 목록 응답은 배열이어야 합니다.');
  return data
      .map((value) => RatingDto.fromJson(value as Map<String, dynamic>))
      .toList();
}

/// 조회는 공개 Client, 등록·수정·삭제는 보호 Client로 보냅니다. (v7)
class RatingApiService {
  RatingApiService(this._publicDio, this._authDio);

  final Dio _publicDio;
  final Dio _authDio;

  Future<List<RatingDto>> fetchMemberRatings(int memberId) async {
    final response = await _publicDio.get<Object?>(
      '/v8/members/$memberId/ratings',
    );
    return parseRatingList(response.data);
  }

  /// body에 memberId를 넣지 않습니다. 사용자는 Authorization 헤더로 식별됩니다.
  Future<RatingDto> createRating(CreateRatingRequest request) async {
    final response = await _authDio.post<Object?>(
      '/v8/ratings',
      data: request.toJson(),
    );
    return parseRatingResult(response.data);
  }

  /// PATCH지만 전체 교체입니다. comment를 생략하면 기존 후기가 null로 덮입니다.
  Future<RatingDto> updateRating({
    required int ratingId,
    required UpdateRatingRequest request,
  }) async {
    final response = await _authDio.patch<Object?>(
      '/v8/ratings/$ratingId',
      data: request.toJson(),
    );
    return parseRatingResult(response.data);
  }

  /// v7부터 삭제 성공은 204가 아니라 result가 null인 200입니다.
  Future<void> deleteRating(int ratingId) async {
    final response = await _authDio.delete<Object?>('/v8/ratings/$ratingId');
    if (response.statusCode != 200) {
      throw StateError('예상하지 못한 삭제 응답: ${response.statusCode}');
    }
  }
}

String writeMyRatingsErrorMessage(DioException error) {
  final status = error.response?.statusCode;
  if (status == 400) return 'memberId 형식을 다시 확인해 주세요.';
  if (status == 404) return '존재하지 않는 회원입니다.';
  return '평점을 불러오지 못했습니다. 잠시 후 다시 시도해 주세요.';
}

/// 서버 message가 사용자용 문장이므로 그대로 보여줍니다.
String writeErrorMessage(DioException error) {
  return apiErrorMessage(error) ?? '요청에 실패했습니다. 잠시 후 다시 시도해 주세요.';
}

/// 403·404는 화면 목록이 서버 상태와 어긋났다는 뜻이므로 다시 조회합니다.
bool shouldRefreshAfterRatingError(DioException error) {
  final code = apiErrorCode(error);
  return code == 'RATING403_1' || code == 'RATING404_1';
}
