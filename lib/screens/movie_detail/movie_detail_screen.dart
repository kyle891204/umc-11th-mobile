import 'package:flutter/material.dart';

import '../../data/mock_movies.dart';
import '../../models/movie.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/rating_dialog.dart';
import 'widgets/movie_detail_header.dart';

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key, required this.movieId});

  /// Path Parameter로 받은 영화 ID 문자열
  final String movieId;

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  late final Movie? _movie = findMovieById(int.tryParse(widget.movieId));
  bool _isFavorite = false;
  double? _myRating;

  void _toggleFavorite() {
    setState(() => _isFavorite = !_isFavorite);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(_isFavorite ? '즐겨찾기에 추가했어요.' : '즐겨찾기에서 삭제했어요.'),
        ),
      );
  }

  Future<void> _openRatingDialog(Movie movie) async {
    final rating = await showDialog<double>(
      context: context,
      builder: (_) =>
          RatingDialog(movieTitle: movie.title, initialRating: _myRating ?? 0),
    );
    if (rating == null || !mounted) return;
    setState(() => _myRating = rating);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${rating.toStringAsFixed(1)}점을 남겼어요.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final movie = _movie;
    if (movie == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('영화를 찾을 수 없어요.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: '즐겨찾기',
            icon: Icon(_isFavorite ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          MovieDetailHeader(movie: movie),
          const SizedBox(height: 24),
          const Text('줄거리', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          Text(movie.overview, style: AppTextStyles.bodyMedium),
          const SizedBox(height: 24),
          if (_myRating != null) ...[
            Text(
              '내 평점 ${_myRating!.toStringAsFixed(1)}점',
              style: AppTextStyles.titleSmall,
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () => _openRatingDialog(movie),
              icon: const Icon(Icons.star_rounded),
              label: Text(_myRating == null ? '평점 남기기' : '평점 수정하기'),
            ),
          ),
        ],
      ),
    );
  }
}
