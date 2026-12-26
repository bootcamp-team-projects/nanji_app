import 'package:flutter/material.dart';

import '../models/congestion.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/event_row.dart';
import '../widgets/lot_panel.dart';
import '../widgets/river_map.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen(
      {super.key,
      required this.state,
      required this.wide,
      required this.openPlan,
      required this.openExplore,
      required this.onParking});

  final AppState state;
  final bool wide;
  final VoidCallback openPlan;
  final void Function(int section, String? region) openExplore;
  final ValueChanged<String> onParking;

  @override
  Widget build(BuildContext context) {
    final lot = state.home!;
    final guide = state.guideOf(lot);
    final here = state.eventsAt(lot.region);
    final others = state.events.where((e) => !here.contains(e));
    final events = [...here, ...others].take(3).toList();
    final left = [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: Row(children: [
          Expanded(
              child: Semantics(
                  header: true,
                  child: Text('한강공원 주차 현황', style: context.text.titleLarge))),
          Text(state.sample ? '예시' : lot.updatedLabel,
              style: context.text.bodySmall),
        ]),
      ),
      RiverMap(
          lots: state.lots,
          selectedId: lot.id,
          isNorth: (l) => state.guideOf(l)?.isNorth ?? false,
          onSelect: state.setHome),
      const _Legend(),
      const Divider(),
      Section(children: [LotPanel(lot: lot, state: state)]),
    ];
    final right = [
      if (state.hasForecast) ...[
        _Departure(state: state, onOpen: openPlan),
        const Band()
      ],
      if (events.isNotEmpty) ...[
        Section(
          title: '한강 행사',
          note: '행사장 옆 주차장의 빈자리를 함께 표시합니다.',
          action: '전체',
          onAction: () => openExplore(0, null),
          children: [
            for (final (i, e) in events.indexed) ...[
              if (i > 0) const Divider(),
              EventRow(event: e, state: state, onParking: onParking)
            ],
          ],
        ),
        const Band(),
      ],
      if (guide != null)
        Section(
          title: '${lot.region} 시설과 명소',
          action: '전체',
          onAction: () => openExplore(1, lot.region),
          children: [
            for (final (i, p) in guide.places.take(4).indexed) ...[
              if (i > 0) const Divider(),
              PlaceRow(place: p, now: state.now)
            ],
          ],
        ),
    ];
    if (!wide) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...left, const Band(), ...right]);
    }
    // 약도가 LayoutBuilder를 쓰므로 IntrinsicHeight 대신 위쪽 정렬로 둡니다.
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
          flex: 11,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
      Expanded(
        flex: 10,
        child: DecoratedBox(
          decoration: BoxDecoration(
              border: Border(left: BorderSide(color: context.c.line))),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: right),
        ),
      ),
    ]);
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Wrap(spacing: 12, runSpacing: 4, children: [
          for (final level in Congestion.values)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: context.c.level(level), shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text(level.label,
                  style: context.text.bodySmall!.copyWith(fontSize: 12.5)),
            ]),
        ]),
      );
}

class _Departure extends StatelessWidget {
  const _Departure({required this.state, required this.onOpen});

  final AppState state;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final best = state.plan.recommended;
    return Section(
      title: '추천 출발 시각',
      action: '시간표',
      onAction: onOpen,
      children: [
        if (best == null)
          Text('현재 빈자리 수를 확인할 수 없어 계산하지 않았습니다.', style: context.text.bodyMedium)
        else
          Row(children: [
            _Time(best.arrival.time.day == state.now.day ? '출발' : '내일 출발',
                clock(best.departure)),
            Expanded(
              child: Column(children: [
                Text('이동 ${state.travelMinutes}분',
                    style: context.text.bodySmall),
                Container(
                    height: 2,
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    color: context.c.primary),
                const SizedBox(height: 16),
              ]),
            ),
            _Time('도착', clock(best.arrival.time)),
            const SizedBox(width: 20),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('예상 빈자리', style: context.text.bodySmall),
              Text('${comma(best.arrival.free)}면',
                  style: context.text.headlineSmall),
              LevelText(best.arrival.level, size: 13.5),
            ]),
          ]),
      ],
    );
  }
}

class _Time extends StatelessWidget {
  const _Time(this.label, this.time);

  final String label;
  final String time;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: context.text.bodySmall),
        Text(time, style: context.text.headlineSmall),
        const SizedBox(height: 18),
      ]);
}
