import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nanji_flutter/models/guide.dart';

void main() {
  final guide = Guide.fromJson(
      jsonDecode(File('assets/guide.json').readAsStringSync())
          as Map<String, dynamic>);
  final now = DateTime(2026, 12, 26, 23, 50);

  test('공원 11곳과, 실제 공원에 연결된 행사만 담는다', () {
    expect(guide.parks.length, 11);
    for (final e in guide.events) {
      expect(e.regions, isNotEmpty);
      expect(e.regions.every(guide.parks.containsKey), isTrue, reason: e.title);
      expect(Uri.parse(e.url).scheme, 'https');
    }
  });

  test('진행 중인 행사를 먼저, 끝난 행사는 보이지 않는다', () {
    final today = mergeEvents(guide.events, const [], now);
    expect(today.first.isOn(now), isTrue);
    expect(today.last.title, contains('눈썰매장'));
    final later = mergeEvents(guide.events, const [], DateTime(2026, 12, 28));
    expect(later.any((e) => e.title == '한강바람축제'), isFalse);
    expect(mergeEvents(guide.events, const [], DateTime(2027, 3)), isEmpty);
  });

  test('같은 행사가 두 자료에 있으면 한 번만 보인다', () {
    final copy = ParkEvent(
        title: '봄 ON 한강',
        regions: const ['여의도'],
        place: '',
        start: now,
        end: now);
    expect(
        mergeEvents(guide.events, [copy], now)
            .where((e) => e.title.contains('ON'))
            .length,
        1);
  });

  test('행사 상태와 시설의 운영 시기를 날짜로 판단한다', () {
    final sled = guide.events.firstWhere((e) => e.title.contains('눈썰매장'));
    expect(sled.statusLabel(now), 'D-5');
    expect(sled.period, '12.31. ~ 2027. 2.14.');
    final wind = guide.events.firstWhere((e) => e.title == '한강바람축제');
    expect(wind.statusLabel(DateTime(2026, 12, 27, 9)), '오늘 종료');
    final fountain =
        guide.parks['난지']!.places.firstWhere((p) => p.name == '거울분수');
    expect(fountain.isOffSeason(now), isTrue);
    expect(fountain.isOffSeason(DateTime(2026, 7)), isFalse);
  });
}
