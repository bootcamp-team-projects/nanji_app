import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lot_panel.dart';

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
      Section(title: '즐겨찾기', children: [
        if (saved.isEmpty)
          Text('주차장 이름 옆 별표를 누르면 여기에 저장됩니다.',
              style: context.text.bodyMedium!.copyWith(color: context.c.sub)),
        for (final (i, lot) in saved.indexed) ...[
          if (i > 0) const Divider(),
          LotRow(lot: lot, onTap: () => showLot(context, lot, state))
        ],
      ]),
      const Band(),
      Section(
          title: '빈자리 알림',
          note: '앱을 열어 둔 동안 5분마다 확인합니다. 푸시 알림은 제공하지 않습니다.',
          children: [
            Text(watching.isEmpty
                ? '설정한 주차장이 없습니다.'
                : '알림 설정: ${watching.map((l) => l.shortName).join(', ')}'),
            for (final a in state.alerts)
              Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('${clock(a.time)}  ${a.message}',
                      style: context.text.titleMedium)),
          ]),
      const Band(),
      Section(title: '화면 모드', children: [
        Row(children: [
          for (final (mode, label) in const [
            (ThemeMode.light, '밝게'),
            (ThemeMode.dark, '어둡게'),
            (ThemeMode.system, '기기 설정')
          ])
            Expanded(
              child: InkWell(
                onTap: () => state.setTheme(mode),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    Icon(
                        state.themeMode == mode
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 20,
                        color: state.themeMode == mode
                            ? context.c.primary
                            : context.c.sub),
                    const SizedBox(width: 6),
                    Flexible(child: Text(label)),
                  ]),
                ),
              ),
            ),
        ]),
      ]),
      const Band(),
      Section(title: '자료 안내', children: [
        InfoRow('주차 현황', '미래한강본부 통합주차포털',
            onTap: () => openLink(
                context,
                Uri.parse(
                    'https://www.ihangangpark.kr/parking/region/region12'))),
        InfoRow('행사·시설', '미래한강본부 누리집',
            onTap: () => openLink(
                context,
                Uri.parse(
                    'https://hangang.seoul.go.kr/www/eventMng/list.do?mid=538'))),
        InfoRow('날씨', 'Open-Meteo',
            onTap: () =>
                openLink(context, Uri.parse('https://open-meteo.com/'))),
        const SizedBox(height: 6),
        Text(
            '서울시 공식 앱이 아닌 개인 프로젝트입니다. 현장 상황과 다를 수 있으니 안내 표지를 우선 확인하시기 바랍니다. 즐겨찾기와 알림 설정은 이 기기에만 저장하며 위치 정보는 수집하지 않습니다.',
            style: context.text.bodySmall),
      ]),
    ]);
  }
}
