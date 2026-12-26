import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../models/lot.dart';
import '../state/app_state.dart';
import 'common.dart';

class LotTile extends StatelessWidget {
  const LotTile(
      {super.key, required this.lot, required this.state, this.distanceKm});

  final Lot lot;
  final AppState state;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final saved = state.favorites.contains(lot.id);
    final small = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showLotDetail(context, lot, state),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 8, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(lot.name,
                        style: Theme.of(context).textTheme.titleMedium)),
                LevelBadge(lot.level),
                IconButton(
                  tooltip: saved ? '즐겨찾기 해제' : '즐겨찾기 추가',
                  onPressed: () => state.toggleFavorite(lot.id),
                  icon: Icon(
                      saved ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: saved ? brand : muted),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(lot.free == null ? '—' : comma(lot.free!),
                                style: const TextStyle(
                                    fontSize: 26,
                                    height: 1.1,
                                    fontWeight: FontWeight.w800,
                                    color: ink)),
                            const SizedBox(width: 6),
                            Text(
                                lot.capacity == null
                                    ? ''
                                    : '/ ${comma(lot.capacity!)}면',
                                style: small),
                            const Spacer(),
                            if (distanceKm != null)
                              Text('${distanceKm!.toStringAsFixed(1)}km',
                                  style: small),
                          ]),
                      const SizedBox(height: 10),
                      RateBar(rate: lot.rate, level: lot.level),
                      if (lot.notice != null) ...[
                        const SizedBox(height: 8),
                        Text(lot.notice!, style: small)
                      ],
                    ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

Future<void> showLotDetail(BuildContext context, Lot lot, AppState state) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 620),
    builder: (context) => ListenableBuilder(
      listenable: state,
      builder: (context, _) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                      child: Text(lot.name,
                          style: Theme.of(context).textTheme.headlineMedium)),
                  LevelBadge(lot.level),
                ]),
                const SizedBox(height: 14),
                Text(
                    lot.free == null
                        ? '빈자리를 확인할 수 없어요'
                        : '${comma(lot.free!)}면 남음 · 전체 ${comma(lot.capacity!)}면',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                RateBar(rate: lot.rate, level: lot.level, height: 10),
                if (lot.notice != null) ...[
                  const SizedBox(height: 14),
                  Notice(lot.notice!)
                ],
                const SizedBox(height: 14),
                Text(
                    state.sample
                        ? '예시 자료이며 실제 주차 정보가 아닙니다.'
                        : '${lot.updatedLabel} · ${lot.source}\n현장 상황과 다를 수 있어요.',
                    style: Theme.of(context).textTheme.bodySmall),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: state.watched.contains(lot.id),
                  onChanged: (_) => state.toggleWatch(lot.id),
                  title: const Text('자리가 나면 앱에서 알려 주기'),
                  subtitle: const Text('앱을 열어 둔 동안 5분마다 확인해요.'),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 50)),
                      onPressed: state.homeId == lot.id
                          ? null
                          : () {
                              state.setHome(lot.id);
                              Navigator.pop(context);
                            },
                      child: Text(state.homeId == lot.id ? '홈에 표시 중' : '홈에 표시'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 50)),
                      onPressed: () => openDirections(context, lot),
                      icon: const Icon(Icons.directions_outlined),
                      label: const Text('길찾기'),
                    ),
                  ),
                ]),
              ]),
        ),
      ),
    ),
  );
}

Future<void> openDirections(BuildContext context, Lot lot) async {
  final uri = lot.point == null
      ? Uri.https('map.kakao.com', '/', {'q': '${lot.name} 주차장'})
      : Uri.parse(
          'https://map.kakao.com/link/to/${Uri.encodeComponent(lot.name)},${lot.lat},${lot.lng}');
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('지도를 열 수 없어요.')));
  }
}
