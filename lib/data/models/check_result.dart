/// v5는 공통 Wrapper 없이 { "available": true } 를 그대로 반환합니다.
class CheckResult {
  const CheckResult({required this.available});

  final bool available;

  factory CheckResult.fromJson(Map<String, dynamic> json) =>
      CheckResult(available: json['available'] as bool);
}
