import 'dart:async';

import 'package:dio/dio.dart';

import 'package:movielog/data/models/tmdb_genre_dto.dart';
import 'package:movielog/data/models/tmdb_movie_detail_dto.dart';
import 'package:movielog/data/models/tmdb_movie_dto.dart';
import 'package:movielog/data/models/tmdb_movie_page_dto.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';

TmdbMovieDto fakeMovie(int id, {String? title}) => TmdbMovieDto(
  id: id,
  title: title ?? '영화 $id',
  overview: '',
  posterPath: null,
  backdropPath: null,
  releaseDate: '2024-01-01',
  genreIds: const [18],
  voteAverage: 8,
  popularity: 1,
);

DioException fakeDioError([int statusCode = 500]) {
  final options = RequestOptions(path: '/');
  return DioException(
    requestOptions: options,
    response: Response(requestOptions: options, statusCode: statusCode),
  );
}

/// 네트워크 없이 TmdbMovieService를 흉내 내는 테스트용 Service
class FakeTmdbMovieService extends TmdbMovieService {
  FakeTmdbMovieService({this.pageSize = 20, this.totalPages = 5})
    : super(Dio());

  final int pageSize;
  final int totalPages;
  final requestedPages = <int>[];
  final requestedGenres = <int?>[];
  bool fail = false;

  /// 설정하면 complete될 때까지 discover 응답을 미룹니다.
  Completer<void>? discoverGate;

  /// 페이지 사이에 중복 id가 섞이도록 페이지마다 5개씩 겹치게 만듭니다.
  @override
  Future<TmdbMoviePageDto> discoverMovies({
    required int page,
    int? genreId,
  }) async {
    requestedPages.add(page);
    requestedGenres.add(genreId);
    final gate = discoverGate;
    if (gate != null) await gate.future;
    if (fail || failingPages.contains(page)) throw fakeDioError();
    final start = (page - 1) * (pageSize - 5);
    return TmdbMoviePageDto(
      page: page,
      results: [
        for (var i = 0; i < pageSize; i++)
          fakeMovie(start + i + (genreId ?? 0) * 1000),
      ],
      totalPages: totalPages,
      totalResults: totalPages * pageSize,
    );
  }

  final searchQueries = <String>[];

  /// 이 page 번호는 실패합니다.
  final Set<int> failingPages = {};

  @override
  Future<TmdbMoviePageDto> searchMovies({
    required int page,
    required String query,
  }) async {
    searchQueries.add(query);
    if (fail || failingPages.contains(page)) throw fakeDioError();
    if (query == '없는영화') {
      return const TmdbMoviePageDto(
        page: 1,
        results: [],
        totalPages: 0,
        totalResults: 0,
      );
    }
    return TmdbMoviePageDto(
      page: page,
      results: [
        for (var i = 0; i < 3; i++)
          fakeMovie(page * 10 + i, title: '$query $page-$i'),
      ],
      totalPages: 2,
      totalResults: 6,
    );
  }

  @override
  Future<TmdbMoviePageDto> fetchPopular({int page = 1}) async {
    if (fail) throw fakeDioError();
    return TmdbMoviePageDto(
      page: 1,
      results: [for (var i = 1; i <= 3; i++) fakeMovie(i)],
      totalPages: 1,
      totalResults: 3,
    );
  }

  @override
  Future<List<TmdbGenreDto>> fetchGenres() async {
    if (fail) throw fakeDioError();
    return const [
      TmdbGenreDto(id: 18, name: '드라마'),
      TmdbGenreDto(id: 878, name: 'SF'),
    ];
  }

  @override
  Future<TmdbMovieDetailDto> fetchMovieDetail(int movieId) async {
    if (fail) throw fakeDioError(404);
    return TmdbMovieDetailDto(
      id: movieId,
      title: '영화 $movieId',
      overview: '',
      posterPath: null,
      backdropPath: null,
      releaseDate: null,
      genres: const [],
      voteAverage: 7,
      runtime: 120,
    );
  }
}
