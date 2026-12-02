import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/models/tmdb_movie_dto.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/load_phase.dart';
import '../../view_models/paged_movies_view_model.dart';
import '../../widgets/movie_page_footer.dart';
import '../../widgets/movielog_button.dart';
import '../../widgets/tmdb_poster_image.dart';

/// 영화 목록과 별도의 PagedMoviesViewModel을 사용합니다.
/// 제출하면 바로 검색하고, 입력이 500ms 멈춰도 자동으로 검색합니다. (Challenge: debounce)
class MovieSearchScreen extends StatefulWidget {
  const MovieSearchScreen({super.key});

  static const debounceDuration = Duration(milliseconds: 500);

  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  final _text = TextEditingController();
  Timer? _debounce;
  String _submittedQuery = '';
  String? _inputError;

  void _submitSearch(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      setState(() => _inputError = '검색어를 입력해 주세요.');
      return;
    }
    if (query == _submittedQuery) return;
    setState(() {
      _inputError = null;
      _submittedQuery = query;
    });
    context.read<PagedMoviesViewModel>().loadInitial(query: query);
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(MovieSearchScreen.debounceDuration, () {
      if (!mounted || value.trim().isEmpty) return;
      _submitSearch(value);
    });
  }

  Future<void> _openMovie(TmdbMovieDto movie) =>
      context.push('/movies/${movie.id}');

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('영화 검색'), centerTitle: true),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _text,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                hintText: '영화 제목을 입력하세요',
                errorText: _inputError,
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: IconButton(
                  tooltip: '검색',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () => _submitSearch(_text.text),
                ),
              ),
            ),
          ),
          Expanded(
            child: Consumer<PagedMoviesViewModel>(
              builder: (context, vm, _) {
                return switch (vm.phase) {
                  LoadPhase.idle => const Center(
                    child: Text(
                      '검색어를 입력해 주세요.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                  LoadPhase.loading => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  LoadPhase.error => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(vm.errorMessage ?? '조회 오류입니다.'),
                        const SizedBox(height: 12),
                        MovieLogButton(label: '다시 시도', onPressed: vm.refresh),
                      ],
                    ),
                  ),
                  LoadPhase.empty => Center(
                    child: Text("'$_submittedQuery' 검색 결과가 없습니다."),
                  ),
                  LoadPhase.ready => ListView.builder(
                    itemCount: vm.movies.length + 1,
                    itemBuilder: (context, index) {
                      if (index == vm.movies.length) {
                        return MoviePageFooter(vm: vm);
                      }
                      final movie = vm.movies[index];
                      return ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: TmdbPosterImage(
                            posterPath: movie.posterPath,
                            width: 40,
                            height: 60,
                            size: 'w92',
                          ),
                        ),
                        title: Text(movie.title),
                        subtitle: movie.releaseYear == null
                            ? null
                            : Text(movie.releaseYear!),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openMovie(movie),
                      );
                    },
                  ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}
