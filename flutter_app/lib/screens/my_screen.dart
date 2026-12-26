import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/lot_tile.dart';

class MyScreen extends StatelessWidget {
  const MyScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final saved =
        state.lots.where((l) => state.favorites.contains(l.id)).toList();
    final watching =
        state.lots.where((l) => state.watched.contains(l.id)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('즐겨찾기'),
      if (saved.isEmpty) const Panel(child: Text('자주 가는 공원의 별표를 누르면 여기에 모여요.')),
      for (final lot in saved) LotTile(lot: lot, state: state),
      const SizedBox(height: 22),
      const SectionTitle('빈자리 알림'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(watching.isEmpty
              ? '공원을 눌러 알림을 켜면, 꽉 찼다가 자리가 났을 때 알려 드려요.'
              : '알림 켜짐: ${watching.map((l) => l.shortName).join(', ')}'),
          for (final a in state.alerts)
            Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('${clock(a.time)}  ${a.message}',
                    style: Theme.of(context).textTheme.titleMedium)),
          const SizedBox(height: 6),
          Text('앱을 열어 둔 동안만 확인하며 푸시 알림은 보내지 않아요.',
              style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
      const SizedBox(height: 22),
      const SectionTitle('자료 안내'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
              '주차 현황은 미래한강본부 통합주차포털이 제공하는 값을 사용해요. 실제 현장과 다를 수 있으니 안내 표지를 우선 확인해 주세요.'),
          const SizedBox(height: 8),
          const Text('즐겨찾기와 알림 설정은 이 기기에만 저장되고, 위치 정보는 수집하지 않아요.'),
          TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => launchUrl(Uri.parse(
                  'https://www.ihangangpark.kr/parking/region/region12')),
              child: const Text('공식 포털 열기')),
        ]),
      ),
    ]);
  }
}
