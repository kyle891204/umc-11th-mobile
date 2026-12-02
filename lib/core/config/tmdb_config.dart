import 'package:flutter_dotenv/flutter_dotenv.dart';

abstract final class TmdbConfig {
  static String get accessToken =>
      dotenv.isInitialized ? dotenv.maybeGet('TMDB_ACCESS_TOKEN') ?? '' : '';

  static const imageBaseUrl = 'https://image.tmdb.org/t/p';
}
