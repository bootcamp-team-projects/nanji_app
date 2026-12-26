import 'package:flutter/material.dart';

import '../main.dart';
import '../models/forecast.dart';
import 'common.dart';

/// 시간대별 예상 점유율 막대. 막대를 누르면 그 시각의 예상 빈자리를 보여 줍니다.
class ForecastChart extends StatefulWidget {
  const ForecastChart({super.key, required this.points, this.highlight});

  final List<ForecastPoint> points;
  final DateTime? highlight;

  @override
  State<ForecastChart> createState() => _ForecastChartState();
}

class _ForecastChartState extends State<ForecastChart> {
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) return const SizedBox.shrink();
    final wanted = _selected ?? widget.highlight;
    final current = widget.points
        .firstWhere((p) => p.time == wanted, orElse: () => widget.points.first);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${clock(current.time)} 예상',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    '${comma(current.free)}면 남음',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            LevelBadge(current.level),
          ]),
      const SizedBox(height: 14),
      SizedBox(
        height: 150,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final p in widget.points)
            Expanded(
              child: Semantics(
                button: true,
                selected: p.time == current.time,
                label: '${p.time.hour}시 예상 ${p.free}면, ${p.level.label}',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => setState(() => _selected = p.time),
                  borderRadius: BorderRadius.circular(6),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (p.time == widget.highlight)
                          const Icon(Icons.star_rounded,
                              size: 16, color: brand),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          height: 6 + 96 * p.rate,
                          decoration: BoxDecoration(
                            color: p.level.color.withValues(
                                alpha: p.time == current.time ? 1 : .42),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('${p.time.hour}',
                            style: TextStyle(
                                fontSize: 12,
                                color: p.time == current.time ? ink : muted,
                                fontWeight: p.time == current.time
                                    ? FontWeight.w800
                                    : FontWeight.w400)),
                      ]),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      Text('막대가 높을수록 붐빕니다. 막대를 누르면 예상 빈자리를 볼 수 있어요.',
          style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
