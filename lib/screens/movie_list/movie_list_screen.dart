import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/mock_movies.dart';
import '../../models/movie.dart';
import '../../widgets/movie_card.dart';
import 'widgets/genre_filter_sheet.dart';
import 'widgets/movie_list_tile.dart';

/// 선택한 장르는 Query Parameter(/movies?genre=드라마,SF)로 URL에 표현합니다.
class MovieListScreen extends StatefulWidget {
  const MovieListScreen({super.key, this.selectedGenres = const {}});

  final Set<String> selectedGenres;

  static Set<String> parseGenres(String? query) =>
      (query ?? '').split(',').where((genre) => genre.isNotEmpty).toSet();

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  bool _isGrid = true;

  List<Movie> get _filtered => widget.selectedGenres.isEmpty
      ? movies
      : movies
            .where((movie) => widget.selectedGenres.contains(movie.genre))
            .toList();

  Future<void> _openFilter() async {
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => GenreFilterSheet(
        genres: movieGenres,
        selected: widget.selectedGenres,
      ),
    );
    if (result == null || !mounted) return;

    final location = Uri(
      path: '/movies',
      queryParameters: result.isEmpty ? null : {'genre': result.join(',')},
    ).toString();
    context.go(location);
  }

  void _openDetail(Movie movie) => context.push('/movies/${movie.id}');

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('영화'),
        actions: [
          IconButton(
            tooltip: _isGrid ? '목록으로 보기' : '격자로 보기',
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
          IconButton(
            tooltip: '장르 필터',
            icon: Badge(
              isLabelVisible: widget.selectedGenres.isNotEmpty,
              label: Text('${widget.selectedGenres.length}'),
              child: const Icon(Icons.filter_list),
            ),
            onPressed: _openFilter,
          ),
        ],
      ),
      body: items.isEmpty
          ? const Center(child: Text('선택한 장르의 영화가 없어요.'))
          : _isGrid
          ? GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 12,
                childAspectRatio: 0.55,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) => MovieCard(
                movie: items[index],
                onTap: () => _openDetail(items[index]),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 24),
              itemBuilder: (context, index) => MovieListTile(
                movie: items[index],
                onTap: () => _openDetail(items[index]),
              ),
            ),
    );
  }
}
