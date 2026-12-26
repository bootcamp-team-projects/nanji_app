import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'congestion.dart';

class ForecastPoint {
  const ForecastPoint(this.time, this.free, this.capacity);

  final DateTime time;
  final int free;
  final int capacity;

  double get rate => 1 - free / capacity;
  Congestion get level => Congestion.fromRate(rate);
}

/// 팀이 만든 Ridge 예측 모델(시간별 변화량)을 앱에서 계산할 수 있게 옮긴 것.
/// 계수는 scripts/train_model.py가 팀 원본 데이터로 만듭니다.
class NanjiModel {
  NanjiModel(this._json);

  final Map<String, dynamic> _json;

  static Future<NanjiModel?> load() async {
    try {
      final text = await rootBundle.loadString('assets/model.json');
      final data = jsonDecode(text) as Map<String, dynamic>;
      return data['available'] == true ? NanjiModel(data) : null;
    } catch (_) {
      return null;
    }
  }

  double _lookup(String table, String key, double fallback) =>
      ((_json[table] as Map?)?[key] as num?)?.toDouble() ?? fallback;

  double _wind(DateTime t) {
    final median = (_json['windMedian'] as num).toDouble();
    final byHour = _lookup('windHour', '${t.hour}', median);
    final byDate =
        _lookup('windMonthDayHour', '${t.month}-${t.day}-${t.hour}', byHour);
    return _lookup('windExact', t.toIso8601String().split('.').first, byDate);
  }

  /// [t] 시각까지 한 시간 동안 늘거나 줄어들 차량 수.
  double delta(DateTime t) {
    final offDay = t.weekday >= 6 ? 1 : 0;
    final month = _lookup('monthWeight', '${t.month}', 1);
    final hour = _lookup('hourWeight', '${t.hour}', 1);
    final x = [
      _lookup('base', '$offDay-${t.hour}', 0) * month * hour,
      month,
      hour,
      offDay.toDouble(),
      math.sin(2 * math.pi * t.hour / 24),
      math.cos(2 * math.pi * t.hour / 24),
      math.sin(2 * math.pi * t.month / 12),
      math.cos(2 * math.pi * t.month / 12),
      0.0, // 공휴일 정보는 아직 연결하지 않음
      _wind(t),
    ];
    var y = (_json['intercept'] as num).toDouble();
    for (var i = 0; i < x.length; i++) {
      final mean = (_json['means'][i] as num).toDouble();
      final scale = (_json['scales'][i] as num).toDouble();
      y += (x[i] - mean) / scale * (_json['coef'][i] as num).toDouble();
    }
    return y;
  }

  List<ForecastPoint> forecast(DateTime now, int capacity, int occupied,
      {int hours = 24}) {
    if (capacity <= 0 || occupied < 0 || occupied > capacity) return const [];
    final start = DateTime(now.year, now.month, now.day, now.hour);
    var count = occupied;
    return List.generate(hours, (i) {
      final time = start.add(Duration(hours: i + 1));
      count = (count + delta(time)).round().clamp(0, capacity).toInt();
      return ForecastPoint(time, capacity - count, capacity);
    });
  }
}
