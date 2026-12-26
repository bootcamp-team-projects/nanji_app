import 'package:flutter/material.dart';

import '../models/trip_plan.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

String minutesLabel(int m) =>
    m < 60 ? '$m분' : (m % 60 == 0 ? '${m ~/ 60}시간' : '${m ~/ 60}시간 ${m % 60}분');

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    if (!state.hasForecast) {
      return Section(title: '출발 시간표', children: [
        const Text('예측 자료가 있는 난지 주차장만 제공합니다.'),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: () => state.setHome('portal-난지'),
            child: const Text('난지 시간표 보기')),
      ]);
    }
    final plan = state.plan;
    final best = plan.recommended;
    final c = context.c;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Section(title: '난지 출발 시간표', note: '난지 주차장까지 걸리는 시간을 선택하세요.', children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in const [15, 30, 45, 60, 90, 120])
            Semantics(
              selected: state.travelMinutes == m,
              button: true,
              child: InkWell(
                onTap: () => state.setTravelMinutes(m),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  constraints:
                      const BoxConstraints(minHeight: 44, minWidth: 64),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                      color: state.travelMinutes == m ? c.primary : null,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color:
                              state.travelMinutes == m ? c.primary : c.line)),
                  child: Text(minutesLabel(m),
                      textAlign: TextAlign.center,
                      style: context.text.titleMedium!.copyWith(
                          fontSize: 15,
                          color:
                              state.travelMinutes == m ? Colors.white : null)),
                ),
              ),
            ),
        ]),
      ]),
      const Band(),
      if (best == null)
        const Section(children: [Text('현재 빈자리 수를 확인할 수 없어 계산하지 않았습니다.')])
      else ...[
        Container(
          color: c.band,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: Row(children: [
            SizedBox(
                width: 64,
                child: Text(
                    best.arrival.time.day == state.now.day ? '오늘 출발' : '내일 출발',
                    style: context.text.bodySmall)),
            SizedBox(
                width: 56, child: Text('도착', style: context.text.bodySmall)),
            Expanded(child: Text('예상 빈자리', style: context.text.bodySmall)),
            Text('혼잡도', style: context.text.bodySmall),
          ]),
        ),
        for (final option in plan.options)
          _Row(option: option, best: identical(option, best)),
      ],
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Text(
            '팀이 2022~2025년 자료로 학습한 모델에 현재 빈자리를 넣어 계산합니다. 06:00~21:00 안에서만 추천하며, 공휴일과 행사는 반영하지 않습니다. 시간이 멀수록 오차가 커질 수 있습니다.',
            style: context.text.bodySmall),
      ),
    ]);
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.option, required this.best});

  final TripOption option;
  final bool best;

  @override
  Widget build(BuildContext context) {
    final a = option.arrival;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      decoration: BoxDecoration(
          color: best ? context.c.primarySoft : null,
          border: Border(bottom: BorderSide(color: context.c.line))),
      child: Row(children: [
        SizedBox(
            width: 64,
            child:
                Text(clock(option.departure), style: context.text.titleLarge)),
        SizedBox(
            width: 56,
            child: Text(clock(a.time), style: context.text.bodyMedium)),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: '${comma(a.free)}면', style: context.text.titleMedium),
              if (best)
                TextSpan(
                    text: '  추천',
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : context.c.primary)),
            ])),
            const SizedBox(height: 4),
            RateBar(rate: a.rate, level: a.level, height: 4),
          ]),
        ),
        SizedBox(
            width: 74,
            child: Align(
                alignment: Alignment.centerRight, child: LevelText(a.level))),
      ]),
    );
  }
}
