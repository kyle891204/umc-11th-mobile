import 'rating_dto.dart';
import 'tmdb_movie_detail_dto.dart';

/// 평점 기록과 TMDB 영화 정보를 한 쌍으로 묶습니다.
class RatingWithMovie {
  const RatingWithMovie({required this.rating, this.movie});

  final RatingDto rating;

  /// TMDB에서 찾지 못했으면 null. 이때도 평점 기록은 화면에 남깁니다.
  final TmdbMovieDetailDto? movie;
}
