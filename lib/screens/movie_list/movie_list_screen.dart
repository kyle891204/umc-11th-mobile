import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/mock_movies.dart';
import '../../models/movie.dart';
import '../../preferences/genre_preference.dart';
import '../../services/fake_movie_service.dart';
import 'widgets/genre_chip_bar.dart';
import 'widgets/movie_grid.dart';
import 'widgets/movie_list_states.dart';

class MovieListInitialData {
  const MovieListInitialData({
    required this.movies,
    required this.selectedGenre,
    required this.sort,
  });

  final List<Movie> movies;
  final String selectedGenre;
  final MovieSort sort;
}

class MovieListScreen extends StatefulWidget {
  const MovieListScreen({
    super.key,
    this.movieService = const FakeMovieService(),
    this.genrePreference,
  });

  final FakeMovieService movieService;
  final GenrePreference? genrePreference;

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  late final GenrePreference _genrePreference =
      widget.genrePreference ?? GenrePreference();
  late Future<MovieListInitialData> _initialFuture;

  /// 디버그 빌드에서 Empty·Error 상태를 확인하기 위한 모드
  MovieLoadMode _loadMode = MovieLoadMode.success;
  String? _selectedGenre;
  MovieSort? _sort;
  bool _isGrid = true;

  @override
  void initState() {
    super.initState();
    // Future는 build가 아니라 initState에서 한 번만 만듭니다.
    _initialFuture = _loadInitialData();
  }

  /// 영화 목록과 저장된 장르·정렬은 서로 의존하지 않으므로 Future.wait로 함께 시작합니다.
  Future<MovieListInitialData> _loadInitialData() async {
    final results = await Future.wait<Object>([
      widget.movieService.fetchMovies(mode: _loadMode),
      _genrePreference.read(),
      _genrePreference.readSort(),
    ]);
    return MovieListInitialData(
      movies: results[0] as List<Movie>,
      selectedGenre: results[1] as String,
      sort: results[2] as MovieSort,
    );
  }

  /// 재시도할 때만 새로운 Future를 만듭니다.
  void _retry() {
    setState(() {
      _initialFuture = _loadInitialData();
    });
  }

  Future<void> _refresh() async {
    _retry();
    try {
      await _initialFuture;
    } catch (_) {
      // 오류 화면은 FutureBuilder가 표시합니다.
    }
  }

  Future<void> _selectGenre(String genre) async {
    setState(() => _selectedGenre = genre);
    await _genrePreference.save(genre);
  }

  Future<void> _selectSort(MovieSort sort) async {
    setState(() => _sort = sort);
    await _genrePreference.saveSort(sort);
  }

  List<Movie> _visibleMovies(List<Movie> source, String genre, MovieSort sort) {
    final filtered = genre == GenrePreference.allGenres
        ? [...source]
        : source.where((movie) => movie.genre == genre).toList();
    switch (sort) {
      case MovieSort.latest:
        filtered.sort((a, b) => b.year.compareTo(a.year));
      case MovieSort.rating:
        filtered.sort((a, b) => b.averageRating.compareTo(a.averageRating));
      case MovieSort.title:
        filtered.sort((a, b) => a.title.compareTo(b.title));
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('영화'),
        actions: [
          IconButton(
            tooltip: _isGrid ? '목록으로 보기' : '격자로 보기',
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
          PopupMenuButton<MovieSort>(
            tooltip: '정렬',
            icon: const Icon(Icons.sort),
            onSelected: _selectSort,
            itemBuilder: (_) => [
              for (final sort in MovieSort.values)
                PopupMenuItem(value: sort, child: Text(sort.label)),
            ],
          ),
          if (kDebugMode)
            PopupMenuButton<MovieLoadMode>(
              tooltip: '로드 모드 (디버그)',
              icon: const Icon(Icons.bug_report_outlined),
              onSelected: (mode) {
                _loadMode = mode;
                _retry();
              },
              itemBuilder: (_) => [
                for (final mode in MovieLoadMode.values)
                  PopupMenuItem(value: mode, child: Text(mode.name)),
              ],
            ),
        ],
      ),
      body: FutureBuilder<MovieListInitialData>(
        future: _initialFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const MovieListLoading();
          }
          if (snapshot.hasError) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: MovieListError(onRetry: _retry),
            );
          }
          final data = snapshot.data;
          if (data == null || data.movies.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: const MovieListEmpty(),
            );
          }

          final genre = _selectedGenre ?? data.selectedGenre;
          final sort = _sort ?? data.sort;
          final visible = _visibleMovies(data.movies, genre, sort);

          return Column(
            children: [
              GenreChipBar(
                genres: const [GenrePreference.allGenres, ...movieGenres],
                selected: genre,
                onSelected: _selectGenre,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: visible.isEmpty
                      ? const MovieListEmpty(message: '선택한 장르의 영화가 없어요.')
                      : MovieGrid(
                          movies: visible,
                          isGrid: _isGrid,
                          onTap: (movie) => context.push('/movies/${movie.id}'),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
