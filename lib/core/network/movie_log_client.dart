import 'package:dio/dio.dart';

/// 워크북 자체 백엔드용 Dio Client. TMDB Client와 baseUrl·헤더가 다르므로 분리합니다.
Dio createMovieLogClient() {
  return Dio(
    BaseOptions(
      baseUrl: 'https://workbook.devnoco.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
}
