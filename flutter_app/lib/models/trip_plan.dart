import 'congestion.dart';
import 'forecast.dart';

/// 추천에 쓰는 이용 시간. 2026-12-26 확인 결과 주차포털은 06:00~21:00,
/// 공원 안내 페이지는 06:00~24:00로 서로 달라 더 짧은 쪽을 씁니다.
const openHour = 6;
const closeHour = 21;

bool isOpenAt(DateTime t) => t.hour >= openHour && t.hour < closeHour;

class TripOption {
  const TripOption(this.departure, this.arrival);

  final DateTime departure;
  final ForecastPoint arrival;
}

/// 이동 시간을 고려해 지금부터 실제로 출발할 수 있는 선택지만 만듭니다.
class TripPlan {
  const TripPlan(this.options, this.recommended);

  factory TripPlan.build({
    required List<ForecastPoint> forecast,
    required DateTime now,
    required int travelMinutes,
  }) {
    final options = <TripOption>[];
    for (final point in forecast) {
      final departure = point.time.subtract(Duration(minutes: travelMinutes));
      if (departure.isBefore(now) || !isOpenAt(point.time)) continue;
      // 하루의 운영 시간이 끝나면 다음 날 선택지는 섞지 않음
      if (options.isNotEmpty &&
          options.first.arrival.time.day != point.time.day) {
        break;
      }
      options.add(TripOption(departure, point));
    }
    return TripPlan(options, _pick(options));
  }

  final List<TripOption> options;
  final TripOption? recommended;

  /// 여유로운 시간 중 가장 이른 때. 없으면 가장 덜 붐비는 때.
  static TripOption? _pick(List<TripOption> options) {
    if (options.isEmpty) return null;
    for (final option in options) {
      if (option.arrival.level == Congestion.free) return option;
    }
    return options.reduce((a, b) => b.arrival.rate < a.arrival.rate ? b : a);
  }
}
