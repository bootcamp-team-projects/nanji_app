import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'explore_screen.dart';
import 'home_screen.dart';
import 'lots_screen.dart';
import 'my_screen.dart';
import 'plan_screen.dart';

const _tabs = [
  (label: '홈', icon: Icons.home_outlined, active: Icons.home),
  (
    label: '주차장',
    icon: Icons.local_parking_outlined,
    active: Icons.local_parking
  ),
  (label: '출발 시간표', icon: Icons.schedule_outlined, active: Icons.schedule),
  (label: '행사·시설', icon: Icons.event_outlined, active: Icons.event),
  (label: '내 정보', icon: Icons.person_outline, active: Icons.person),
];

class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});

  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final _scroll = ScrollController();
  int _tab = 0;
  int _section = 0;
  String? _region;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _open(int tab) {
    setState(() => _tab = tab);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _explore(int section, String? region) {
    _section = section;
    _region = region;
    _open(3);
  }

  void _parking(String id) {
    widget.state.setHome(id);
    _open(0);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _Header(state: state, wide: wide, tab: _tab, onTab: _open),
          if (state.sample)
            Notice('예시 자료입니다. 실제 주차 정보가 아닙니다.',
                action: '다시 연결', onAction: state.refresh)
          else if (state.failed && state.lots.isNotEmpty)
            Notice(
                '새 정보를 받지 못해 ${state.fetchedAt == null ? '이전' : clock(state.fetchedAt!)} 자료를 표시합니다.',
                action: '다시 시도',
                onAction: state.refresh),
          Expanded(
            child: ColoredBox(
              color: wide ? c.band : c.surface,
              child: RefreshIndicator(
                onRefresh: state.refresh,
                child: SingleChildScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Center(
                    child: Container(
                      color: c.surface,
                      constraints:
                          BoxConstraints(maxWidth: _tab < 2 ? 1120 : 760),
                      child: Material(
                          color: c.surface,
                          child: state.lots.isEmpty
                              ? _Empty(state: state)
                              : _screen(state, wide)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
      bottomNavigationBar: wide
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.line))),
              child: SafeArea(
                child: SizedBox(
                  height: 58,
                  child: Row(children: [
                    for (final (i, t) in _tabs.indexed)
                      Expanded(
                        child: Semantics(
                          selected: i == _tab,
                          button: true,
                          child: InkResponse(
                            onTap: () => _open(i),
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(i == _tab ? t.active : t.icon,
                                      size: 24,
                                      color: i == _tab ? c.primary : c.sub),
                                  const SizedBox(height: 2),
                                  Text(t.label,
                                      textScaler:
                                          MediaQuery.textScalerOf(context)
                                              .clamp(maxScaleFactor: 1.2),
                                      style: TextStyle(
                                          fontSize: 11.5,
                                          height: 1.2,
                                          fontWeight: i == _tab
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          color:
                                              i == _tab ? c.primary : c.sub)),
                                ]),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
    );
  }

  Widget _screen(AppState state, bool wide) => switch (_tab) {
        0 => HomeScreen(
            state: state,
            wide: wide,
            openPlan: () => _open(2),
            openExplore: _explore,
            onParking: _parking),
        1 => LotsScreen(state: state, wide: wide),
        2 => PlanScreen(state: state),
        3 => ExploreScreen(
            state: state,
            section: _section,
            region: _region,
            onChanged: (s, r) => setState(() {
                  _section = s;
                  _region = r;
                }),
            onParking: _parking),
        _ => MyScreen(state: state),
      };
}

class _Header extends StatelessWidget {
  const _Header(
      {required this.state,
      required this.wide,
      required this.tab,
      required this.onTab});

  final AppState state;
  final bool wide;
  final int tab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final weather = state.weather;
    return Container(
      height: wide ? 64 : 52,
      decoration: BoxDecoration(
          color: c.surface, border: Border(bottom: BorderSide(color: c.line))),
      padding: const EdgeInsets.only(left: 20, right: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Row(children: [
            Text('자리난지',
                style: context.text.titleLarge!
                    .copyWith(fontSize: 20, color: c.primary)),
            if (wide) ...[
              const SizedBox(width: 36),
              for (final (i, t) in _tabs.indexed)
                InkWell(
                  onTap: () => onTab(i),
                  child: Container(
                    height: 63,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                        border: Border(
                            bottom: BorderSide(
                                width: 3,
                                color: i == tab
                                    ? c.primary
                                    : Colors.transparent))),
                    child: Text(t.label,
                        style: context.text.titleMedium!
                            .copyWith(color: i == tab ? c.primary : null)),
                  ),
                ),
            ],
            const Spacer(),
            if (weather != null)
              Text(
                  '${weather.label} ${weather.temperature.toStringAsFixed(0)}℃',
                  style: context.text.bodyMedium),
            IconButton(
              tooltip: '새로고침',
              onPressed: state.loading ? null : state.refresh,
              icon: state.loading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 96),
        child: Column(children: [
          if (state.loading || !state.failed) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: 18),
            const Text('주차 현황을 불러오는 중입니다.'),
          ] else ...[
            Text('주차 정보를 불러오지 못했습니다', style: context.text.titleLarge),
            const SizedBox(height: 6),
            Text('잠시 후 다시 시도해 주세요.', style: context.text.bodySmall),
            const SizedBox(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              FilledButton(
                  onPressed: state.refresh, child: const Text('다시 시도')),
              const SizedBox(width: 8),
              OutlinedButton(
                  onPressed: state.showSample, child: const Text('예시로 보기')),
            ]),
          ],
        ]),
      );
}
