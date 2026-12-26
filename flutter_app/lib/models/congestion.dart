import 'package:flutter/material.dart';

/// 혼잡 단계. 현황과 예측이 같은 기준을 쓰도록 이 파일에서만 정의합니다.
enum Congestion {
  free('여유', Color(0xff1f7a4d), Color(0xffe3f4ea)),
  normal('보통', Color(0xff1f6fb2), Color(0xffe4f1fb)),
  busy('혼잡', Color(0xffa85b00), Color(0xfffdf0dc)),
  full('매우 혼잡', Color(0xffb3303c), Color(0xfffbe6e8)),
  unknown('확인 필요', Color(0xff5b6872), Color(0xffedf1f4));

  const Congestion(this.label, this.color, this.background);

  final String label;
  final Color color;
  final Color background;

  /// 점유율(0~1) 기준: 40% 미만 여유, 70% 미만 보통, 90% 미만 혼잡, 그 이상 매우 혼잡.
  static Congestion fromRate(double? rate) {
    if (rate == null) return unknown;
    if (rate < .4) return free;
    if (rate < .7) return normal;
    if (rate < .9) return busy;
    return full;
  }
}
