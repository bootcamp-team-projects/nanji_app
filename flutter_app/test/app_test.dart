import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nanji_flutter/main.dart';
import 'package:nanji_flutter/models/forecast.dart';
import 'package:nanji_flutter/models/lot.dart';
import 'package:nanji_flutter/models/guide.dart';
import 'package:nanji_flutter/services/parking_api.dart';
import 'package:nanji_flutter/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeApi extends ParkingApi {
  FakeApi(this.answers);
  final List<List<Lot>?> answers;
  int calls = 0;

  @override
  Future<List<ParkEvent>> fetchEvents() async => const [];

  @override
  Future<Weather?> fetchWeather() async => const Weather(-10.7, 0, 4.4);

  @override
  Future<List<Lot>> fetch() async {
    final answer = answers[calls < answers.length ? calls : answers.length - 1];
    calls++;
    if (answer == null) throw Exception('offline');
    return answer;
  }
}

Lot nanji(int reported) => Lot(
    id: 'portal-난지',
    region: '난지',
    name: '난지 한강공원',
    capacity: 620,
    reported: reported);

final _model = NanjiModel(
  jsonDecode(File('assets/model.json').readAsStringSync())
      as Map<String, dynamic>,
);
Future<NanjiModel?> loadModel() async => _model;
final _guide = Guide.fromJson(
    jsonDecode(File('assets/guide.json').readAsStringSync())
        as Map<String, dynamic>);
Future<Guide> loadGuide() async => _guide;

/// 실제 글꼴로 줄 길이를 재야 화면 넘침을 정확히 확인할 수 있습니다.
Future<void> loadFonts() async {
  final loader = FontLoader('Pretendard');
  for (final weight in ['Regular', 'SemiBold', 'Bold']) {
    final bytes = File('assets/fonts/Pretendard-$weight.otf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(loadFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final size in const [Size(320, 640), Size(390, 844), Size(1280, 800)]) {
    testWidgets('다섯 화면이 넘침 없이 열린다 ${size.width.toInt()}px', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = AppState(
          loadModel: loadModel,
          loadGuide: loadGuide,
          api: FakeApi([sampleLots]),
          clock: () => DateTime(2026, 12, 26, 11, 9));
      await tester.pumpWidget(ParkingApp(state: state));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(find.text('추천 출발 시각'), findsOneWidget);
      for (final tab in ['주차장', '출발 시간표', '행사·시설', '내 정보', '홈']) {
        await tester.tap(find.text(tab).last);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('연결 실패를 숨기지 않고, 예시는 직접 선택해야 보인다', (tester) async {
    await tester.pumpWidget(ParkingApp(
        state: AppState(
            loadModel: loadModel, loadGuide: loadGuide, api: FakeApi([null]))));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.text('주차 정보를 불러오지 못했습니다'), findsOneWidget);
    await tester.tap(find.text('예시로 보기'));
    await tester.pump();
    expect(find.textContaining('실제 주차 정보가 아닙니다'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('꽉 찼다가 자리가 나면 알림을 남기고, 실패해도 이전 자료를 유지한다', (tester) async {
    SharedPreferences.setMockInitialValues({
      'nanji.watched.v1': ['portal-난지']
    });
    final state = AppState(
        loadModel: loadModel,
        loadGuide: loadGuide,
        api: FakeApi([
          [nanji(3)],
          [nanji(80)],
          null
        ]));
    await state.start();
    expect(state.alerts, isEmpty);
    await state.refresh();
    expect(state.alerts.single.message, contains('80면'));
    await state.refresh();
    expect(state.failed, isTrue);
    expect(state.lots.single.free, 80);
    state.dispose();
  });
}
