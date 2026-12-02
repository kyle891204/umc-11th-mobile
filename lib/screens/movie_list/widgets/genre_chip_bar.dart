import 'package:flutter/material.dart';

import '../../../data/models/tmdb_genre_dto.dart';

/// Genre API로 받은 id/name으로 Chip을 구성합니다. 첫 Chip "전체"는 id가 null입니다.
class GenreChipBar extends StatelessWidget {
  const GenreChipBar({
    super.key,
    required this.genres,
    required this.selectedGenreId,
    required this.onSelected,
    this.enabled = true,
  });

  final List<TmdbGenreDto> genres;
  final int? selectedGenreId;
  final ValueChanged<int?> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final items = <(int?, String)>[
      (null, '전체'),
      for (final genre in genres) (genre.id, genre.name),
    ];
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (id, name) = items[index];
          return ChoiceChip(
            label: Text(name),
            selected: id == selectedGenreId,
            onSelected: enabled ? (_) => onSelected(id) : null,
          );
        },
      ),
    );
  }
}
