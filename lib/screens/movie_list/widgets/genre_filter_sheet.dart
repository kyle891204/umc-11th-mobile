import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';

/// 장르 다중 선택 BottomSheet.
/// 체크하는 동안에는 Sheet 내부 상태만 바뀌고, 확인을 눌러야 선택 결과를 pop으로 돌려줍니다.
class GenreFilterSheet extends StatefulWidget {
  const GenreFilterSheet({
    super.key,
    required this.genres,
    required this.selected,
  });

  final List<String> genres;
  final Set<String> selected;

  @override
  State<GenreFilterSheet> createState() => _GenreFilterSheetState();
}

class _GenreFilterSheetState extends State<GenreFilterSheet> {
  late final Set<String> _draft = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [Text('장르 선택', style: AppTextStyles.titleMedium)],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: widget.genres.length,
                itemBuilder: (context, index) {
                  final genre = widget.genres[index];
                  return CheckboxListTile(
                    value: _draft.contains(genre),
                    title: Text(genre),
                    onChanged: (checked) => setState(() {
                      checked == true
                          ? _draft.add(genre)
                          : _draft.remove(genre);
                    }),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(_draft),
                    child: const Text('확인'),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
