import 'package:flutter_test/flutter_test.dart';
import 'package:nanji_flutter/models/forecast.dart';
import 'package:nanji_flutter/models/trip_plan.dart';

List<ForecastPoint> hourly(DateTime from, List<int> free) => [
      for (var i = 0; i < free.length; i++)
        ForecastPoint(from.add(Duration(hours: i)), free[i], 100)
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('이미 지난 출발 시각은 제안하지 않는다', () {
    final now = DateTime(2026, 12, 26, 14, 40);
    final plan = TripPlan.build(
        forecast: hourly(DateTime(2026, 12, 26, 15), [50, 50, 50, 50]),
        now: now,
        travelMinutes: 60);
    expect(plan.options.first.departure, DateTime(2026, 12, 26, 15));
    expect(plan.options.every((o) => !o.departure.isBefore(now)), isTrue);
  });

  test('운영 시간 밖은 비어 있어도 추천하지 않는다', () {
    final plan = TripPlan.build(
        forecast:
            hourly(DateTime(2026, 12, 26, 19), [20, 25, 90, 95, 99, 100, 100]),
        now: DateTime(2026, 12, 26, 18),
        travelMinutes: 30);
    expect(plan.options.map((o) => o.arrival.time.hour), [19, 20]);
    expect(plan.recommended!.arrival.time.hour, 20);
  });

  test('여유로운 시간이 여럿이면 가장 이른 때를 추천한다', () {
    final plan = TripPlan.build(
        forecast: hourly(DateTime(2026, 12, 26, 10), [30, 65, 90]),
        now: DateTime(2026, 12, 26, 9),
        travelMinutes: 15);
    expect(plan.recommended!.arrival.time.hour, 11);
  });

  test('마감 뒤에는 다음 날 운영 시간만 제안한다', () {
    final plan = TripPlan.build(
        forecast: hourly(DateTime(2026, 12, 26, 22), List.filled(24, 80)),
        now: DateTime(2026, 12, 26, 21, 30),
        travelMinutes: 30);
    expect(plan.options.first.arrival.time, DateTime(2026, 12, 27, 6));
    expect(plan.options.every((o) => o.arrival.time.day == 27), isTrue);
  });

  test('실제 모델로 1년간 추천이 항상 운영 시간 안에 있다', () async {
    final model = (await NanjiModel.load())!;
    for (var d = 0; d < 365; d++) {
      for (var h = 0; h < 24; h += 3) {
        final now = DateTime(2026, 1, 1 + d, h, 40);
        final plan = TripPlan.build(
            forecast: model.forecast(now, 620, 250, hours: 36),
            now: now,
            travelMinutes: 60);
        expect(isOpenAt(plan.recommended!.arrival.time), isTrue,
            reason: '$now');
        expect(plan.recommended!.departure.isBefore(now), isFalse,
            reason: '$now');
      }
    }
  });
}
