import 'dart:convert';

import 'package:flutter/services.dart';

/// 공원 안의 시설이나 주변 명소.
class Place {
  const Place(this.name, this.kind, this.note, this.months);

  final String name;
  final String kind;
  final String note;

  /// 운영하는 달 [시작, 끝]. null이면 계절 제한 정보가 없음.
  final (int, int)? months;

  bool isOffSeason(DateTime now) {
    final m = months;
    return m != null && (now.month < m.$1 || now.month > m.$2);
  }
}

class ParkGuide {
  const ParkGuide(
      {required this.region,
      required this.isNorth,
      required this.address,
      required this.tel,
      required this.url,
      required this.amenities,
      required this.places});

  final String region;
  final bool isNorth;
  final String address;
  final String tel;
  final String url;

  /// 공식 안내에 개수가 적힌 편의시설만 담습니다.
  final Map<String, int> amenities;
  final List<Place> places;
}

class ParkEvent {
  const ParkEvent(
      {required this.title,
      required this.regions,
      required this.place,
      required this.start,
      required this.end,
      this.time = '',
      this.fee = '',
      this.url = ''});

  static ParkEvent? tryParse(Map<String, dynamic> json) {
    final start = DateTime.tryParse('${json['start']}');
    final end = DateTime.tryParse('${json['end']}');
    if (start == null || end == null) return null;
    return ParkEvent(
      title: '${json['title']}',
      regions: [for (final r in json['regions'] as List? ?? const []) '$r'],
      place: '${json['place'] ?? ''}',
      start: start,
      end: end,
      time: '${json['time'] ?? ''}',
      fee: '${json['fee'] ?? ''}',
      url: '${json['url'] ?? ''}',
    );
  }

  final String title;
  final List<String> regions;
  final String place;
  final DateTime start;
  final DateTime end;
  final String time;
  final String fee;
  final String url;

  static DateTime _day(DateTime t) => DateTime.utc(t.year, t.month, t.day);

  bool isOver(DateTime now) => _day(end).isBefore(_day(now));
  bool isOn(DateTime now) => !isOver(now) && !_day(start).isAfter(_day(now));

  /// 진행 중 / D-5 / 오늘 종료
  String statusLabel(DateTime now) {
    if (!isOn(now)) return 'D-${_day(start).difference(_day(now)).inDays}';
    final left = _day(end).difference(_day(now)).inDays;
    return left == 0 ? '오늘 종료' : '진행 중';
  }

  String get period {
    String short(DateTime t) => '${t.month}.${t.day}.';
    if (_day(start) == _day(end)) return short(start);
    return '${short(start)} ~ ${end.year == start.year ? '' : '${end.year}. '}${short(end)}';
  }
}

/// 미래한강본부 공식 안내를 확인해 정리한 공원 정보와 행사.
class Guide {
  const Guide(
      {required this.parks, required this.events, required this.checked});

  factory Guide.fromJson(Map<String, dynamic> json) => Guide(
        checked: '${json['checked']}',
        parks: {
          for (final p in json['parks'] as List)
            '${p['region']}': ParkGuide(
              region: '${p['region']}',
              isNorth: p['side'] == 'north',
              address: '${p['address']}',
              tel: '${p['tel']}',
              url: '${p['url']}',
              amenities: {
                for (final e in (p['amenities'] as Map).entries)
                  if (e.value != null) '${e.key}': (e.value as num).toInt(),
              },
              places: [
                for (final x in p['places'] as List)
                  Place(
                      '${x['name']}',
                      '${x['kind']}',
                      '${x['note']}',
                      x['months'] == null
                          ? null
                          : (
                              (x['months'][0] as num).toInt(),
                              (x['months'][1] as num).toInt()
                            )),
              ],
            ),
        },
        events: [
          for (final e in json['events'] as List)
            ParkEvent.tryParse(Map<String, dynamic>.from(e as Map))
        ].nonNulls.toList(),
      );

  static const empty = Guide(parks: {}, events: [], checked: '');

  static Future<Guide> load() async {
    try {
      return Guide.fromJson(
          jsonDecode(await rootBundle.loadString('assets/guide.json'))
              as Map<String, dynamic>);
    } catch (_) {
      return empty;
    }
  }

  final Map<String, ParkGuide> parks;
  final List<ParkEvent> events;
  final String checked;
}

/// 끝난 행사와 중복을 빼고, 진행 중인 행사를 먼저, 그 안에서는 먼저 끝나는 순으로 정렬합니다.
List<ParkEvent> mergeEvents(
    List<ParkEvent> official, List<ParkEvent> remote, DateTime now) {
  final seen = <String>{};
  String key(ParkEvent e) => e.title.replaceAll(RegExp(r'[^0-9A-Za-z가-힣]'), '');
  final list = [
    for (final e in [...official, ...remote])
      if (!e.isOver(now) && seen.add(key(e))) e,
  ];
  return list
    ..sort((a, b) {
      final on = (a.isOn(now) ? 0 : 1).compareTo(b.isOn(now) ? 0 : 1);
      if (on != 0) return on;
      return a.isOn(now) ? a.end.compareTo(b.end) : a.start.compareTo(b.start);
    });
}

class Weather {
  const Weather(this.temperature, this.code, this.wind);

  final double temperature;
  final int code;
  final double wind;

  String get label => switch (code) {
        0 => '맑음',
        1 || 2 => '구름 조금',
        3 => '흐림',
        45 || 48 => '안개',
        >= 51 && <= 67 => '비',
        >= 71 && <= 77 || 85 || 86 => '눈',
        >= 80 && <= 82 => '소나기',
        >= 95 => '뇌우',
        _ => '',
      };
}
