import 'package:flutter/material.dart';

import '../models/guide.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// 행사와, 행사장 옆 주차장에 지금 자리가 있는지를 함께 보여 줍니다.
class EventRow extends StatelessWidget {
  const EventRow(
      {super.key,
      required this.event,
      required this.state,
      required this.onParking});

  final ParkEvent event;
  final AppState state;
  final ValueChanged<String> onParking;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: 72,
                child: Align(
                    alignment: Alignment.topLeft,
                    child: Tag(event.statusLabel(state.now),
                        strong: event.isOn(state.now)))),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title, style: context.text.titleMedium),
                    const SizedBox(height: 1),
                    Text(
                        [event.period, event.place]
                            .where((x) => x.isNotEmpty)
                            .join('  '),
                        style: context.text.bodySmall),
                    const SizedBox(height: 3),
                    Text.rich(_parking(context), style: context.text.bodySmall),
                  ]),
            ),
            Icon(Icons.chevron_right, color: context.c.sub, size: 20),
          ]),
        ),
      );

  TextSpan _parking(BuildContext context) {
    final lots =
        [for (final r in event.regions) state.lotIn(r)].nonNulls.toList();
    if (lots.isEmpty) return const TextSpan(text: '주차 정보 없음');
    return TextSpan(children: [
      const TextSpan(text: '주차 '),
      for (final (i, lot) in lots.indexed) ...[
        if (i > 0) const TextSpan(text: ' · '),
        TextSpan(text: '${lot.region} '),
        TextSpan(
            text: lot.free == null ? '확인 필요' : '${comma(lot.free!)}면',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.c.level(lot.level))),
      ],
    ]);
  }

  void _open(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        constraints: const BoxConstraints(maxWidth: 600),
        builder: (sheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(event.title, style: context.text.headlineSmall),
                  const SizedBox(height: 12),
                  InfoRow('기간', event.period),
                  if (event.time.isNotEmpty) InfoRow('시간', event.time),
                  if (event.place.isNotEmpty) InfoRow('장소', event.place),
                  if (event.fee.isNotEmpty) InfoRow('요금', event.fee),
                  const SizedBox(height: 6),
                  Text('날씨와 현장 사정에 따라 바뀔 수 있으니 방문 전 공식 안내를 확인하시기 바랍니다.',
                      style: context.text.bodySmall),
                  const SizedBox(height: 16),
                  for (final region in event.regions)
                    if (state.lotIn(region) case final lot?)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(sheet);
                            onParking(lot.id);
                          },
                          child: Text(
                              '${lot.region} 주차장 보기 · ${lot.free == null ? '확인 필요' : '${comma(lot.free!)}면'}'),
                        ),
                      ),
                  if (event.url.isNotEmpty)
                    OutlinedButton(
                        onPressed: () =>
                            openLink(context, Uri.parse(event.url)),
                        child: const Text('공식 안내 열기')),
                ]),
          ),
        ),
      );
}

class PlaceRow extends StatelessWidget {
  const PlaceRow(
      {super.key, required this.place, required this.now, this.region});

  final Place place;
  final DateTime now;
  final String? region;

  @override
  Widget build(BuildContext context) {
    final off = place.isOffSeason(now);
    final months = place.months;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 72,
            child: Text(region ?? place.kind, style: context.text.bodySmall)),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(place.name,
                style: context.text.titleMedium!
                    .copyWith(color: off ? context.c.sub : null)),
            Text(region == null ? place.note : '${place.kind} · ${place.note}',
                style: context.text.bodySmall),
          ]),
        ),
        if (months != null) ...[
          const SizedBox(width: 8),
          Tag(off ? '${months.$1}~${months.$2}월 운영' : '운영 시기', strong: !off)
        ],
      ]),
    );
  }
}
