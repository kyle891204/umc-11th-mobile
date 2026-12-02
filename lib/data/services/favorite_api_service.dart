import 'package:dio/dio.dart';

import '../models/common_response.dart';
import '../models/favorite_check_dto.dart';
import '../models/favorite_response_dto.dart';

/// /v8/favorites. 보호 Client(JWT Interceptor)를 사용하며 memberId를 보내지 않습니다.
/// 해제·여부 조회 경로에는 favoriteId가 아니라 TMDB movieId를 넣습니다.
class FavoriteApiService {
  FavoriteApiService(this._dio);

  final Dio _dio;

  Future<FavoriteResponseDto> addFavorite({required int movieId}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/v8/favorites',
      data: {'movieId': movieId},
    );
    final result = CommonResponse.fromJson(
      response.data!,
      FavoriteResponseDto.fromJson,
    ).result;
    if (result == null) throw StateError('즐겨찾기 등록 result가 없습니다.');
    return result;
  }

  /// 없으면 빈 배열입니다.
  Future<List<FavoriteResponseDto>> fetchMyFavorites() async {
    final response = await _dio.get<Map<String, dynamic>>('/v8/favorites');
    final body = CommonResponse<List<FavoriteResponseDto>>.fromJson(
      response.data!,
      (value) => (value! as List).map(FavoriteResponseDto.fromJson).toList(),
    );
    return body.result ?? const [];
  }

  Future<FavoriteCheckDto> checkFavorite({required int movieId}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v8/favorites/$movieId',
    );
    final result = CommonResponse.fromJson(
      response.data!,
      (value) => FavoriteCheckDto.fromJson(value, movieId: movieId),
    ).result;
    if (result == null) throw StateError('즐겨찾기 여부 result가 없습니다.');
    return result;
  }

  /// 200, result null. 평점 v6 삭제(204)와 다릅니다.
  Future<void> deleteFavorite({required int movieId}) async {
    await _dio.delete<Object?>('/v8/favorites/$movieId');
  }
}
