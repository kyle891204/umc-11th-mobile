/// v6부터 쓰기 API 성공 응답과 모든 오류 응답을 감싸는 공통 형식
class CommonResponse<T> {
  const CommonResponse({
    required this.isSuccess,
    required this.code,
    required this.message,
    this.result,
  });

  final bool isSuccess;
  final String code;
  final String message;
  final T? result;

  factory CommonResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? value) parseResult,
  ) {
    final rawResult = json['result'];
    return CommonResponse(
      isSuccess: json['isSuccess'] as bool,
      code: json['code'] as String,
      message: json['message'] as String,
      result: rawResult == null ? null : parseResult(rawResult),
    );
  }

  /// DioException의 응답 본문이 공통 형식이면 파싱하고, 아니면 null을 반환합니다.
  static CommonResponse<Object?>? tryParseError(Object? data) {
    if (data is! Map<String, dynamic>) return null;
    if (data['code'] is! String || data['message'] is! String) return null;
    return CommonResponse.fromJson(data, (value) => value);
  }
}
