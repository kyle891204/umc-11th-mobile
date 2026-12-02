import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:movielog/models/movie.dart';
import 'package:movielog/preferences/genre_preference.dart';
import 'package:movielog/screens/movie_list/movie_list_screen.dart';
import 'package:movielog/screens/movie_list/widgets/movie_list_states.dart';
import 'package:movielog/services/fake_movie_service.dart';

/// 첫 호출은 실패하고 이후에는 성공하는 Service
class _FlakyMovieService extends FakeMovieService {
  _FlakyMovieService() : super(delay: const Duration(milliseconds: 800));

  int calls = 0;

  @override
  Future<List<Movie>> fetchMovies({
    MovieLoadMode mode = MovieLoadMode.success,
  }) {
    calls++;
    return super.fetchMovies(
      mode: calls == 1 ? MovieLoadMode.failure : MovieLoadMode.success,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('Loading → Error → 다시 시도 → Success 순서로 화면이 바뀐다', (tester) async {
    final service = _FlakyMovieService();
    await tester.pumpWidget(
      MaterialApp(home: MovieListScreen(movieService: service)),
    );

    expect(find.byType(MovieListLoading), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MovieListError), findsOneWidget);
    expect(find.textContaining('MovieLoadException'), findsNothing);

    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    expect(find.byType(MovieListLoading), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ChoiceChip), findsWidgets);
    expect(service.calls, 2);
  });

  testWidgets('저장된 장르가 있으면 해당 장르가 선택된 상태로 복원된다', (tester) async {
    await GenrePreference().save('SF');
    await tester.pumpWidget(
      const MaterialApp(
        home: MovieListScreen(
          movieService: FakeMovieService(delay: Duration.zero),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'SF'),
    );
    expect(chip.selected, isTrue);
    expect(find.text('우주의 끝에서'), findsOneWidget);
    expect(find.text('별빛 아래 우리'), findsNothing);
  });
}
