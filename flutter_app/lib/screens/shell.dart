import 'package:flutter/material.dart';

import '../main.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'find_screen.dart';
import 'home_screen.dart';
import 'my_screen.dart';
import 'plan_screen.dart';

const _tabs = [
  (label: '홈', icon: Icons.home_outlined, active: Icons.home),
  (label: '출발 계획', icon: Icons.schedule_outlined, active: Icons.schedule),
  (label: '주차장 찾기', icon: Icons.map_outlined, active: Icons.map),
  (
    label: '내 주차장',
    icon: Icons.star_outline_rounded,
    active: Icons.star_rounded
  ),
];

class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});

  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  void _open(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final body = SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          key: PageStorageKey(_tab),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(wide ? 32 : 18, 4, wide ? 32 : 18, 32),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.sample) ...[
                        Notice('예시 자료로 둘러보는 중이에요. 실제 주차 정보가 아닙니다.',
                            icon: Icons.science_outlined,
                            action: TextButton(
                                onPressed: state.refresh,
                                child: const Text('다시 연결'))),
                        const SizedBox(height: 14),
                      ] else if (state.failed && state.lots.isNotEmpty) ...[
                        Notice(
                            '새 정보를 가져오지 못해 ${state.fetchedAt == null ? '이전' : clock(state.fetchedAt!)} 자료를 보여 드려요.',
                            icon: Icons.cloud_off_outlined,
                            action: TextButton(
                                onPressed: state.refresh,
                                child: const Text('다시 시도'))),
                        const SizedBox(height: 14),
                      ],
                      if (state.lots.isEmpty)
                        _Empty(state: state)
                      else
                        _screen(state, wide),
                    ]),
              ),
            ),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: wide ? 32 : 18,
        title: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.local_parking_rounded, color: brand),
          SizedBox(width: 6),
          Text('자리난지',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  letterSpacing: -.4)),
        ]),
        actions: [
          if (state.fetchedAt != null)
            Text('${clock(state.fetchedAt!)} 조회',
                style: Theme.of(context).textTheme.bodySmall),
          IconButton(
            tooltip: '새로고침',
            onPressed: state.loading ? null : state.refresh,
            icon: state.loading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
          ),
          SizedBox(width: wide ? 22 : 8),
        ],
      ),
      body: wide
          ? Row(children: [
              NavigationRail(
                backgroundColor: const Color(0xfff4f8fb),
                selectedIndex: _tab,
                onDestinationSelected: _open,
                labelType: NavigationRailLabelType.all,
                minWidth: 104,
                destinations: [
                  for (final t in _tabs)
                    NavigationRailDestination(
                        icon: Icon(t.icon),
                        selectedIcon: Icon(t.active),
                        label: Text(t.label),
                        padding: const EdgeInsets.symmetric(vertical: 6))
                ],
              ),
              const VerticalDivider(width: 1, color: line),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              backgroundColor: Colors.white,
              selectedIndex: _tab,
              onDestinationSelected: _open,
              destinations: [
                for (final t in _tabs)
                  NavigationDestination(
                      icon: Icon(t.icon),
                      selectedIcon: Icon(t.active),
                      label: t.label)
              ],
            ),
    );
  }

  Widget _screen(AppState state, bool wide) => switch (_tab) {
        0 => HomeScreen(
            state: state,
            wide: wide,
            openPlan: () => _open(1),
            openFind: () => _open(2)),
        1 => PlanScreen(state: state, wide: wide),
        2 => FindScreen(state: state, wide: wide),
        _ => MyScreen(state: state),
      };
}

class _Empty extends StatelessWidget {
  const _Empty({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 90),
        child: Column(children: [
          if (state.loading || !state.failed) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: 18),
            const Text('한강공원 주차 현황을 불러오고 있어요.'),
          ] else ...[
            const Icon(Icons.cloud_off_outlined, size: 42, color: muted),
            const SizedBox(height: 14),
            Text('주차 정보를 불러오지 못했어요',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            const Text('잠시 후 다시 시도해 주세요.', style: TextStyle(color: muted)),
            const SizedBox(height: 20),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton(
                  onPressed: state.refresh, child: const Text('다시 시도')),
              OutlinedButton(
                  onPressed: state.showSample, child: const Text('예시로 둘러보기')),
            ]),
          ],
        ]),
      );
}
