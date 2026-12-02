import 'favorite_response_dto.dart';
import 'tmdb_movie_detail_dto.dart';

/// 즐겨찾기 응답과 TMDB 영화 정보를 movieId로 합친 카드 데이터
class FavoriteListItem {
  const FavoriteListItem({
    required this.favorite,
    this.movie,
    this.errorMessage,
  });

  final FavoriteResponseDto favorite;
  final TmdbMovieDetailDto? movie;
  final String? errorMessage;

  bool get hasMovie => movie != null;
}
