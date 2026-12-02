/// 서버 평점은 1~5 사이 정수입니다. 반 점을 조용히 toInt()로 바꾸지 않고 오류로 막습니다.
int validateServerScore(double value) {
  if (value < 1 || value > 5 || value != value.roundToDouble()) {
    throw ArgumentError('서버 평점은 1~5 사이 정수여야 합니다.');
  }
  return value.toInt();
}

class CreateRatingRequest {
  const CreateRatingRequest({
    required this.movieId,
    required this.score,
    this.comment,
  });

  /// TMDB 영화 ID (목록 index가 아님)
  final int movieId;
  final int score;
  final String? comment;

  Map<String, dynamic> toJson() => {
    'movieId': movieId,
    'score': score,
    if (comment != null && comment!.trim().isNotEmpty)
      'comment': comment!.trim(),
  };
}

class UpdateRatingRequest {
  const UpdateRatingRequest({required this.score, this.comment});

  final int score;

  /// null을 보내면 기존 후기가 지워집니다. 유지하려면 기존 값을 그대로 보냅니다.
  final String? comment;

  Map<String, dynamic> toJson() => {'score': score, 'comment': comment};
}
