import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/event_row.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen(
      {super.key,
      required this.state,
      required this.section,
      required this.region,
      required this.onChanged,
      required this.onParking});

  final AppState state;

  /// 0 행사, 1 시설·명소
  final int section;
  final String? region;
  final void Function(int section, String? region) onChanged;
  final ValueChanged<String> onParking;

  @override
  Widget build(BuildContext context) {
    final guide = state.guide;
    final events = region == null ? state.events : state.eventsAt(region!);
    final parks = [
      for (final p in guide.parks.values)
        if (region == null || p.region == region) p
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (final (i, label) in const ['행사', '시설·명소'].indexed)
          Expanded(
            child: Semantics(
              selected: section == i,
              button: true,
              child: InkWell(
                onTap: () => onChanged(i, region),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              width: section == i ? 2 : 1,
                              color: section == i
                                  ? context.c.text
                                  : context.c.line))),
                  child: Text(label,
                      style: context.text.titleMedium!.copyWith(
                          color: section == i ? null : context.c.sub)),
                ),
              ),
            ),
          ),
      ]),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(children: [
          for (final r in [null, ...guide.parks.keys])
            TextButton(
              style: TextButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  foregroundColor:
                      r == region ? context.c.primary : context.c.sub),
              onPressed: () => onChanged(section, r),
              child: Text(r ?? '전체',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          r == region ? FontWeight.w700 : FontWeight.w400)),
            ),
        ]),
      ),
      const Divider(),
      if (section == 0)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (events.isEmpty)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 56),
                  child: Center(
                      child: Text('확인된 행사가 없습니다.',
                          style: context.text.bodyMedium))),
            for (final (i, e) in events.indexed) ...[
              if (i > 0) const Divider(),
              EventRow(event: e, state: state, onParking: onParking)
            ],
          ]),
        )
      else
        for (final (i, park) in parks.indexed) ...[
          if (i > 0) const Band(),
          Section(
            title: '${park.region}한강공원',
            note: park.address,
            action: '공식 안내',
            onAction: () => openLink(context, Uri.parse(park.url)),
            children: [
              for (final (j, p) in park.places.indexed) ...[
                if (j > 0) const Divider(),
                PlaceRow(place: p, now: state.now)
              ],
            ],
          ),
        ],
      const Divider(),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Text(
            '자료: 서울특별시 미래한강본부 누리집, ${guide.checked} 확인. 일정과 운영 여부는 바뀔 수 있습니다.',
            style: context.text.bodySmall),
      ),
    ]);
  }
}
