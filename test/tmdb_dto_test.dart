import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/data/models/tmdb_movie_dto.dart';
import 'package:movielog/data/models/tmdb_movie_page_dto.dart';

void main() {
  test('snake_case JSON을 TmdbMovieDto로 변환하고 null 값을 기본값으로 처리한다', () {
    final dto = TmdbMovieDto.fromJson({
      'id': 550,
      'title': null,
      'poster_path': null,
      'genre_ids': [18, 53],
      'vote_average': 8.4,
    });
    expect(dto.id, 550);
    expect(dto.title, '제목 없음');
    expect(dto.overview, '');
    expect(dto.posterPath, isNull);
    expect(dto.genreIds, [18, 53]);
    expect(dto.releaseYear, isNull);
    expect(dto.starRating, closeTo(4.2, 0.001));
  });

  test('페이지 DTO는 results와 metadata를 함께 변환한다', () {
    final page = TmdbMoviePageDto.fromJson({
      'page': 1,
      'results': [
        {'id': 1, 'title': 'A', 'release_date': '2024-05-01'},
      ],
      'total_pages': 10,
      'total_results': 200,
    });
    expect(page.results.single.releaseYear, '2024');
    expect(page.totalPages, 10);
  });
}
