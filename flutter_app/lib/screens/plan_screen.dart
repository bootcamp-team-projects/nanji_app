import 'package:flutter/material.dart';

import '../main.dart';
import '../models/trip_plan.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/forecast_chart.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key, required this.state, required this.wide});

  final AppState state;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (!state.hasForecast) {
      return Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('출발 계획은 난지 한강공원만 제공해요', style: text.titleLarge),
          const SizedBox(height: 6),
          const Text('예측 모델이 난지 주차장 자료로 만들어졌기 때문이에요.'),
          const SizedBox(height: 14),
          FilledButton(
              onPressed: () => state.setHome('portal-난지'),
              child: const Text('난지로 바꾸기')),
        ]),
      );
    }
    final plan = state.plan;
    final best = plan.recommended;
    final controls =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('난지까지 얼마나 걸리나요?', style: text.headlineMedium),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final m in const [15, 30, 45, 60, 90, 120])
          ChoiceChip(
            label: Text(m < 60
                ? '$m분'
                : (m % 60 == 0 ? '${m ~/ 60}시간' : '${m ~/ 60}시간 ${m % 60}분')),
            selected: state.travelMinutes == m,
            onSelected: (_) => state.setTravelMinutes(m),
            showCheckmark: false,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          ),
      ]),
      const SizedBox(height: 20),
      if (best == null)
        const Panel(child: Text('현재 빈자리 수를 확인할 수 없어 계획을 세울 수 없어요.'))
      else
        Panel(
          child: ForecastChart(
            key: ValueKey(best.arrival.time),
            points: state.forecast
                .where((p) =>
                    isOpenAt(p.time) && p.time.day == best.arrival.time.day)
                .toList(),
            highlight: best.arrival.time,
          ),
        ),
      const SizedBox(height: 12),
      Text(
          '운영 시간 06:00~21:00 안에서만 추천해요. 팀이 2022~2025년 자료로 만든 모델에 현재 빈자리를 넣어 계산하며, 공휴일과 행사는 반영하지 않아요. 시간이 멀수록 오차가 커질 수 있어요.',
          style: text.bodySmall),
    ]);
    final options =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (best != null)
        SectionTitle(best.arrival.time.day == state.now.day
            ? '오늘 출발할 수 있는 시간'
            : '내일 출발할 수 있는 시간'),
      for (final option in plan.options)
        _OptionRow(option: option, recommended: identical(option, best)),
    ]);
    if (!wide) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [controls, const SizedBox(height: 24), options]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 3, child: controls),
      const SizedBox(width: 28),
      Expanded(flex: 2, child: options),
    ]);
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.option, required this.recommended});

  final TripOption option;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    final arrival = option.arrival;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: recommended ? brand : line, width: recommended ? 2 : 1),
      ),
      child: Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('${clock(option.departure)} 출발',
                  style: Theme.of(context).textTheme.titleMedium),
              if (recommended)
                const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Text('추천',
                        style: TextStyle(
                            color: brand,
                            fontWeight: FontWeight.w800,
                            fontSize: 13))),
            ]),
            Text('${clock(arrival.time)} 도착 · 약 ${comma(arrival.free)}면',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        LevelBadge(arrival.level),
      ]),
    );
  }
}
