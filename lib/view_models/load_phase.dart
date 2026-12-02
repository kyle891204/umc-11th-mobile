enum LoadPhase {
  /// 아직 요청하지 않은 상태 (검색 화면 첫 진입)
  idle,

  /// 첫 로딩 중 (검색어·장르가 바뀐 새 조건의 첫 page 포함)
  loading,

  /// 표시할 목록이 있는 상태. 다음 page 로딩은 isLoadingMore로 따로 구분합니다.
  ready,
  empty,
  error,
}
