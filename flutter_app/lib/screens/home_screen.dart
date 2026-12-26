import 'package:flutter/material.dart';

import '../main.dart';
import '../models/lot.dart';
import '../models/trip_plan.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/forecast_chart.dart';
import '../widgets/lot_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen(
      {super.key,
      required this.state,
      required this.wide,
      required this.openPlan,
      required this.openFind});

  final AppState state;
  final bool wide;
  final VoidCallback openPlan;
  final VoidCallback openFind;

  @override
  Widget build(BuildContext context) {
    final lot = state.home!;
    final others = state.lots
        .where((l) => l.id != lot.id && l.rate != null)
        .toList()
      ..sort((a, b) => a.rate!.compareTo(b.rate!));
    final main =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Current(state: state, lot: lot),
      const SizedBox(height: 22),
      const SectionTitle('언제 가면 좋을까요?'),
      _Forecast(state: state, openPlan: openPlan),
    ]);
    final side =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('지금 여유로운 다른 공원',
          trailing:
              TextButton(onPressed: openFind, child: const Text('전체 보기'))),
      if (others.isEmpty) const Panel(child: Text('비교할 수 있는 공원 정보가 없어요.')),
      for (final l in others.take(3)) LotTile(lot: l, state: state),
    ]);
    if (!wide) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [main, const SizedBox(height: 24), side]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 3, child: main),
      const SizedBox(width: 28),
      Expanded(flex: 2, child: side),
    ]);
  }
}

class _Current extends StatelessWidget {
  const _Current({required this.state, required this.lot});

  final AppState state;
  final Lot lot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
      decoration: BoxDecoration(
          color: const Color(0xffd5ebf9),
          borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Flexible(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: lot.id,
                isExpanded: true,
                borderRadius: BorderRadius.circular(14),
                style: Theme.of(context).textTheme.titleLarge,
                onChanged: (id) => id == null ? null : state.setHome(id),
                items: [
                  for (final l in state.lots)
                    DropdownMenuItem(
                        value: l.id,
                        child: Text(l.name, overflow: TextOverflow.ellipsis))
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          LevelBadge(lot.level),
        ]),
        const SizedBox(height: 10),
        Semantics(
          label: lot.free == null
              ? '빈자리 확인 필요'
              : '빈자리 ${lot.free}면, 전체 ${lot.capacity}면',
          excludeSemantics: true,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(lot.free == null ? '—' : comma(lot.free!),
                style: const TextStyle(
                    fontSize: 64,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    color: ink,
                    letterSpacing: -2)),
            const SizedBox(width: 9),
            Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                    '면 남음 / 전체 ${lot.capacity == null ? '—' : comma(lot.capacity!)}면',
                    style: const TextStyle(fontSize: 16, color: ink))),
          ]),
        ),
        const SizedBox(height: 18),
        RateBar(rate: lot.rate, level: lot.level, height: 12),
        const SizedBox(height: 12),
        Text(
            [
              if (!state.sample) lot.updatedLabel,
              if (lot.notice != null) lot.notice!
            ].join('\n'),
            style: const TextStyle(
                fontSize: 13, height: 1.5, color: Color(0xff2f4a58))),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: ink, minimumSize: const Size(0, 48)),
          onPressed: () => openDirections(context, lot),
          icon: const Icon(Icons.directions_outlined),
          label: const Text('길찾기'),
        ),
      ]),
    );
  }
}

class _Forecast extends StatelessWidget {
  const _Forecast({required this.state, required this.openPlan});

  final AppState state;
  final VoidCallback openPlan;

  @override
  Widget build(BuildContext context) {
    if (!state.hasForecast) {
      return Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('예측은 난지 한강공원만 제공해요. 팀이 분석한 자료가 난지 주차장 기준이기 때문이에요.'),
          const SizedBox(height: 10),
          OutlinedButton(
              onPressed: () => state.setHome('portal-난지'),
              child: const Text('난지 예측 보기')),
        ]),
      );
    }
    final plan = state.plan;
    final best = plan.recommended;
    if (best == null) {
      return const Panel(child: Text('현재 빈자리 수를 확인할 수 없어 예측을 보여 드릴 수 없어요.'));
    }
    final tomorrow = best.arrival.time.day != state.now.day;
    final chart = state.forecast
        .where((p) => isOpenAt(p.time) && p.time.day == best.arrival.time.day)
        .toList();
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${tomorrow ? '내일 ' : ''}${clock(best.departure)}에 출발하세요',
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 2),
        Text(
            '이동 ${state.travelMinutes}분, ${clock(best.arrival.time)} 도착 시 약 ${comma(best.arrival.free)}면이 남을 것으로 예상돼요.'),
        const SizedBox(height: 18),
        ForecastChart(
            key: ValueKey(best.arrival.time),
            points: chart,
            highlight: best.arrival.time),
        const SizedBox(height: 12),
        OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48)),
            onPressed: openPlan,
            child: const Text('이동 시간 바꾸고 비교하기')),
      ]),
    );
  }
}
