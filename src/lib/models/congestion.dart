/// 혼잡 단계. 현황과 예측이 같은 기준을 쓰도록 이 파일에서만 정의합니다.
enum Congestion {
  free('여유'),
  normal('보통'),
  busy('혼잡'),
  full('매우 혼잡'),
  unknown('확인 필요');

  const Congestion(this.label);

  final String label;

  /// 점유율(0~1) 기준: 40% 미만 여유, 70% 미만 보통, 90% 미만 혼잡, 그 이상 매우 혼잡.
  static Congestion fromRate(double? rate) {
    if (rate == null) return unknown;
    if (rate < .4) return free;
    if (rate < .7) return normal;
    if (rate < .9) return busy;
    return full;
  }
}
