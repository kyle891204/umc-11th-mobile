import 'tmdb_genre_dto.dart';

class TmdbMovieDetailDto {
  const TmdbMovieDetailDto({
    required this.id,
    required this.title,
    required this.overview,
    required this.posterPath,
    required this.backdropPath,
    required this.releaseDate,
    required this.genres,
    required this.voteAverage,
    required this.runtime,
  });

  final int id;
  final String title;
  final String overview;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final List<TmdbGenreDto> genres;
  final double voteAverage;
  final int? runtime;

  String? get releaseYear {
    final date = releaseDate;
    if (date == null || date.length < 4) return null;
    return date.substring(0, 4);
  }

  double get starRating => voteAverage / 2;

  factory TmdbMovieDetailDto.fromJson(Map<String, dynamic> json) {
    return TmdbMovieDetailDto(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? '제목 없음',
      overview: json['overview'] as String? ?? '',
      posterPath: json['poster_path'] as String?,
      backdropPath: json['backdrop_path'] as String?,
      releaseDate: json['release_date'] as String?,
      genres: (json['genres'] as List<dynamic>? ?? const [])
          .map((item) => TmdbGenreDto.fromJson(item as Map<String, dynamic>))
          .toList(),
      voteAverage: (json['vote_average'] as num? ?? 0).toDouble(),
      runtime: (json['runtime'] as num?)?.toInt(),
    );
  }
}
