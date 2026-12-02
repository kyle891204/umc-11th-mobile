import '../models/movie.dart';

const movieGenres = ['드라마', 'SF', '스릴러', '판타지', '로맨스'];

const movies = [
  Movie(
    id: 1,
    title: '별빛 아래 우리',
    genre: '드라마',
    year: 2024,
    posterAsset: 'assets/images/posters/hero_under_the_starlight.jpg',
    averageRating: 4.5,
    overview: '작은 바닷가 마을에서 다시 만난 두 친구가 잊고 지낸 꿈을 되찾아 가는 이야기.',
  ),
  Movie(
    id: 2,
    title: '우주의 끝에서',
    genre: 'SF',
    year: 2024,
    posterAsset: 'assets/images/posters/poster_echoes_of_the_void.jpg',
    averageRating: 4.2,
    overview: '마지막 탐사선에 홀로 남은 항해사가 우주 끝에서 들려오는 신호를 추적한다.',
  ),
  Movie(
    id: 3,
    title: '심연을 걷는 자',
    genre: '스릴러',
    year: 2023,
    posterAsset: 'assets/images/posters/poster_abyss_walker.jpg',
    averageRating: 3.9,
    overview: '실종 사건을 쫓던 형사가 도시 지하에 숨겨진 비밀과 마주한다.',
  ),
  Movie(
    id: 4,
    title: '속삭이는 숲',
    genre: '판타지',
    year: 2023,
    posterAsset: 'assets/images/posters/poster_whispering_woods.jpg',
    averageRating: 4.0,
    overview: '사라진 동생을 찾아 금지된 숲에 들어간 소녀가 숲의 목소리를 듣게 된다.',
  ),
  Movie(
    id: 5,
    title: '네 번째 오후',
    genre: '로맨스',
    year: 2022,
    posterAsset: 'assets/images/posters/poster_fourth_afternoon.jpg',
    averageRating: 4.3,
    overview: '매주 같은 카페에서 마주치는 두 사람의 네 번의 오후를 담았다.',
  ),
  Movie(
    id: 6,
    title: '밤의 그림자',
    genre: '스릴러',
    year: 2022,
    posterAsset: 'assets/images/posters/poster_night_shadows.jpg',
    averageRating: 3.7,
    overview: '야간 경비원이 매일 밤 같은 시각에 나타나는 그림자의 정체를 쫓는다.',
  ),
];

Movie? findMovieById(int? id) {
  for (final movie in movies) {
    if (movie.id == id) return movie;
  }
  return null;
}
