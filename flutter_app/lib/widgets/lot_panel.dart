import 'package:flutter/material.dart';

import '../models/lot.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// 선택한 주차장의 현황과 할 수 있는 일. 홈과 주차장 상세가 함께 씁니다.
class LotPanel extends StatelessWidget {
  const LotPanel({super.key, required this.lot, required this.state});

  final Lot lot;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final guide = state.guideOf(lot);
    final saved = state.favorites.contains(lot.id);
    final watched = state.watched.contains(lot.id);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text('${lot.name} 주차장', style: context.text.titleLarge)),
        IconButton(
          tooltip: watched ? '빈자리 알림 끄기' : '빈자리 알림 켜기',
          onPressed: () {
            state.toggleWatch(lot.id);
            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(SnackBar(
                  content: Text(watched
                      ? '빈자리 알림을 껐습니다.'
                      : '앱을 열어 둔 동안 빈자리가 생기면 알립니다.')));
          },
          icon: Icon(
              watched ? Icons.notifications_active : Icons.notifications_none,
              color: watched ? context.c.primary : context.c.sub),
        ),
        IconButton(
            tooltip: saved ? '즐겨찾기 해제' : '즐겨찾기 추가',
            onPressed: () => state.toggleFavorite(lot.id),
            icon: Icon(saved ? Icons.star : Icons.star_border,
                color: saved ? context.c.primary : context.c.sub)),
      ]),
      Semantics(
        label: lot.free == null
            ? '빈자리 확인 필요'
            : '빈자리 ${lot.free}면, 전체 ${lot.capacity}면, ${lot.level.label}',
        excludeSemantics: true,
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(lot.free == null ? '-' : comma(lot.free!),
                  style: context.text.displaySmall),
              const SizedBox(width: 4),
              Text('/ ${lot.capacity == null ? '-' : comma(lot.capacity!)}면',
                  style:
                      context.text.bodyLarge!.copyWith(color: context.c.sub)),
              const Spacer(),
              LevelText(lot.level, size: 18),
            ]),
      ),
      const SizedBox(height: 8),
      RateBar(rate: lot.rate, level: lot.level),
      if (lot.notice != null)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(lot.notice!, style: context.text.bodySmall)),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
            child: FilledButton(
                onPressed: () => openLink(context, directionsUri(lot)),
                child: const Text('길찾기'))),
        if (guide != null) ...[
          const SizedBox(width: 8),
          Expanded(
              child: OutlinedButton(
                  onPressed: () =>
                      openLink(context, Uri(scheme: 'tel', path: guide.tel)),
                  child: const Text('안내센터 전화'))),
        ],
      ]),
      if (guide != null) ...[
        const SizedBox(height: 12),
        InfoRow('주소', guide.address),
        InfoRow('안내센터', guide.tel),
        if (lot.region == AppState.forecastRegion)
          const InfoRow(
              '이용 시간', '공원 안내 06:00~24:00\n주차포털 06:00~21:00 (방문 전 확인)'),
        if (_amenities(guide.amenities) case final line when line.isNotEmpty)
          InfoRow('편의시설', line),
      ],
    ]);
  }

  String _amenities(Map<String, int> a) => [
        for (final (key, label) in const [
          ('parking', '주차장'),
          ('toilet', '화장실'),
          ('store', '매점'),
          ('playground', '놀이터')
        ])
          if (a[key] case final n?) '$label $n',
      ].join(' · ');
}

class LotRow extends StatelessWidget {
  const LotRow(
      {super.key, required this.lot, required this.onTap, this.distance});

  final Lot lot;
  final VoidCallback onTap;
  final double? distance;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lot.name, style: context.text.titleMedium),
                    const SizedBox(height: 5),
                    RateBar(rate: lot.rate, level: lot.level, height: 4),
                    if (distance != null)
                      Text('직선거리 ${distance!.toStringAsFixed(1)}km',
                          style: context.text.bodySmall),
                  ]),
            ),
            SizedBox(
              width: 116,
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: lot.free == null ? '-' : comma(lot.free!),
                      style: context.text.titleLarge),
                  TextSpan(
                      text:
                          ' /${lot.capacity == null ? '-' : comma(lot.capacity!)}',
                      style: context.text.bodySmall),
                ])),
                LevelText(lot.level, size: 13.5),
              ]),
            ),
            Icon(Icons.chevron_right, color: context.c.sub, size: 20),
          ]),
        ),
      );
}

Future<void> showLot(BuildContext context, Lot lot, AppState state) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (_) => ListenableBuilder(
        listenable: state,
        builder: (_, __) => SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: LotPanel(lot: lot, state: state))),
      ),
    );
