import 'package:flutter_test/flutter_test.dart';
import 'package:nanji_flutter/models/congestion.dart';
import 'package:nanji_flutter/models/lot.dart';
import 'package:nanji_flutter/screens/find_screen.dart';

Lot lot(int? capacity, int? reported) =>
    Lot(id: 'x', name: 'x', capacity: capacity, reported: reported);

void main() {
  test('정상 집계는 그대로 표시한다', () {
    expect(lot(332, 254).free, 254);
    expect(lot(332, 254).level, Congestion.free);
    expect(lot(332, 254).notice, isNull);
  });

  test('가능 대수가 전체보다 조금 많으면 전체 면수로 보정하고 알린다 (난지 637/620)', () {
    final nanji = lot(620, 637);
    expect(nanji.free, 620);
    expect(nanji.occupied, 0);
    expect(nanji.level, Congestion.free);
    expect(nanji.notice, contains('637'));
  });

  test('크게 어긋난 집계는 숫자를 만들지 않는다 (여의도 2247/1776)', () {
    final yeouido = lot(1776, 2247);
    expect(yeouido.free, isNull);
    expect(yeouido.level, Congestion.unknown);
    expect(yeouido.notice, contains('2247'));
  });

  test('값이 없거나 음수면 빈자리로 해석하지 않는다', () {
    expect(lot(620, null).free, isNull);
    expect(lot(620, -1).free, isNull);
    expect(lot(null, 10).free, isNull);
  });

  test('현황과 예측이 같은 혼잡 기준을 쓴다', () {
    expect(Congestion.fromRate(.39), Congestion.free);
    expect(Congestion.fromRate(.67), Congestion.normal);
    expect(Congestion.fromRate(.7), Congestion.busy);
    expect(Congestion.fromRate(.9), Congestion.full);
    expect(Congestion.fromRate(null), Congestion.unknown);
  });

  test('기존 API 형식(occupied)과 시각 표기를 읽는다', () {
    final l = Lot.fromJson({
      'id': 1,
      'name': 'a',
      'capacity': 10,
      'occupied': 8,
      'updated': '11:09:07 AM KST'
    });
    expect(l.free, 2);
    expect(l.updatedLabel, '오전 11:09 기준');
  });

  test('검색, 필터, 정렬. 확인 필요한 곳은 뒤로 보낸다', () {
    const lots = [
      Lot(
          id: 'a',
          name: '여의도',
          capacity: 1776,
          reported: 2247,
          lat: 37.53,
          lng: 126.92),
      Lot(
          id: 'b',
          name: '난지',
          capacity: 100,
          reported: 90,
          lat: 37.568,
          lng: 126.872),
      Lot(
          id: 'c',
          name: '뚝섬',
          capacity: 100,
          reported: 5,
          lat: 37.529,
          lng: 127.069),
    ];
    expect(searchLots(lots).map((l) => l.id), ['b', 'c', 'a']);
    expect(searchLots(lots, onlyFree: true).map((l) => l.id), ['b']);
    expect(searchLots(lots, query: '뚝').single.id, 'c');
    expect(searchLots(lots, sort: LotSort.near, from: lots[1]).map((l) => l.id),
        ['b', 'a', 'c']);
  });
}
