import 'package:latlong2/latlong.dart';

import 'congestion.dart';

/// 한강공원 지구별 주차장 현황.
class Lot {
  const Lot({
    required this.id,
    required this.name,
    this.region = '',
    this.address = '',
    this.capacity,
    this.reported,
    this.lat,
    this.lng,
    this.updated = '',
    this.source = '',
  });

  factory Lot.fromJson(Map<String, dynamic> json) {
    final capacity = (json['capacity'] as num?)?.toInt();
    final occupied = (json['occupied'] as num?)?.toInt();
    final reported = (json['reported'] as num?)?.toInt() ??
        (capacity != null && occupied != null ? capacity - occupied : null);
    return Lot(
      id: json['id'].toString(),
      name: json['name'].toString(),
      region: json['region']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      capacity: capacity,
      reported: reported,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      updated: json['updated']?.toString() ?? '',
      source: json['source']?.toString() ?? '',
    );
  }

  /// 공식 집계가 전체 면수를 이 비율까지 넘으면 "거의 비어 있음"으로 보고,
  /// 그보다 크게 넘으면 값을 믿지 않습니다.
  static const tolerance = 1.1;

  final String id;
  final String name;
  final String region;
  final String address;
  final int? capacity;

  /// 제공처가 알려 준 주차 가능 대수(보정 전 원본 값).
  final int? reported;
  final double? lat;
  final double? lng;
  final String updated;
  final String source;

  String get shortName => region.isEmpty ? name : region;

  /// 주차 가능 대수가 전체 면수보다 많은 집계 오류.
  bool get isMismatch =>
      capacity != null && reported != null && reported! > capacity!;

  int? get free {
    final total = capacity;
    final value = reported;
    if (total == null || value == null || total <= 0 || value < 0) return null;
    if (value <= total) return value;
    return value <= total * tolerance ? total : null;
  }

  int? get occupied => free == null ? null : capacity! - free!;
  double? get rate => free == null ? null : occupied! / capacity!;
  Congestion get level => Congestion.fromRate(rate);
  LatLng? get point => lat == null || lng == null ? null : LatLng(lat!, lng!);

  /// 집계가 이상할 때 사용자에게 보여 줄 설명. 정상이면 null.
  String? get notice {
    if (reported == null) return '제공처에서 빈자리 수를 제공하지 않았습니다.';
    if (!isMismatch) return null;
    return free == null
        ? '공식 집계(가능 $reported대)가 전체 $capacity면보다 크게 많아 표시하지 않습니다.'
        : '공식 집계(가능 $reported대)가 전체 면수보다 많아 $capacity면으로 표시합니다.';
  }

  /// 포털 표기(11:09:07 AM KST)를 한국어로 바꿉니다.
  String get updatedLabel {
    final match =
        RegExp(r'(\d{1,2}):(\d{2})(?::\d{2})?\s*([AP]M)?').firstMatch(updated);
    if (match == null) return updated.isEmpty ? '시각 미제공' : updated;
    final half = match[3];
    final prefix = half == null ? '' : (half == 'AM' ? '오전 ' : '오후 ');
    return '$prefix${int.parse(match[1]!)}:${match[2]} 기준';
  }
}

/// 연결 없이 화면을 둘러볼 때만 쓰는 예시. 화면에 항상 "예시"라고 표시합니다.
const sampleLots = [
  Lot(
      id: 'portal-난지',
      region: '난지',
      name: '난지 한강공원',
      capacity: 620,
      reported: 372,
      lat: 37.568439,
      lng: 126.872548),
  Lot(
      id: 'portal-망원',
      region: '망원',
      name: '망원 한강공원',
      capacity: 332,
      reported: 71,
      lat: 37.544463,
      lng: 126.911188),
  Lot(
      id: 'portal-여의도',
      region: '여의도',
      name: '여의도 한강공원',
      capacity: 1776,
      reported: 640,
      lat: 37.530916,
      lng: 126.926394),
  Lot(
      id: 'portal-뚝섬',
      region: '뚝섬',
      name: '뚝섬 한강공원',
      capacity: 674,
      reported: 458,
      lat: 37.529132,
      lng: 127.069157),
];
