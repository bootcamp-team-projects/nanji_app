import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../models/congestion.dart';
import '../models/lot.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/lot_tile.dart';

enum LotSort {
  comfortable('여유로운 순'),
  near('가까운 순'),
  name('이름순');

  const LotSort(this.label);
  final String label;
}

/// 목록 검색·정렬. 화면과 분리해 테스트합니다.
List<Lot> searchLots(List<Lot> lots,
    {String query = '',
    bool onlyFree = false,
    LotSort sort = LotSort.comfortable,
    Lot? from}) {
  final q = query.trim().toLowerCase();
  final found = lots.where((l) {
    if (onlyFree &&
        !(l.level == Congestion.free || l.level == Congestion.normal)) {
      return false;
    }
    return q.isEmpty || '${l.name} ${l.region}'.toLowerCase().contains(q);
  }).toList();
  found.sort((a, b) => switch (sort) {
        LotSort.comfortable => (a.rate ?? 2).compareTo(b.rate ?? 2),
        LotSort.near =>
          (distanceKm(from, a) ?? 1e9).compareTo(distanceKm(from, b) ?? 1e9),
        LotSort.name => a.name.compareTo(b.name),
      });
  return found;
}

double? distanceKm(Lot? a, Lot b) => a?.point == null || b.point == null
    ? null
    : const Distance()(a!.point!, b.point!) / 1000;

class FindScreen extends StatefulWidget {
  const FindScreen({super.key, required this.state, required this.wide});

  final AppState state;
  final bool wide;

  @override
  State<FindScreen> createState() => _FindScreenState();
}

class _FindScreenState extends State<FindScreen> {
  final _search = TextEditingController();
  LotSort _sort = LotSort.comfortable;
  bool _onlyFree = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final lots = searchLots(state.lots,
        query: _search.text,
        onlyFree: _onlyFree,
        sort: _sort,
        from: state.home);
    final list =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: '공원 이름 검색',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: '검색어 지우기',
                  onPressed: () => setState(_search.clear),
                  icon: const Icon(Icons.close)),
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: line)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      const SizedBox(height: 10),
      Row(children: [
        FilterChip(
            label: const Text('여유·보통만'),
            selected: _onlyFree,
            onSelected: (v) => setState(() => _onlyFree = v)),
        const Spacer(),
        DropdownButton<LotSort>(
          value: _sort,
          underline: const SizedBox.shrink(),
          style: Theme.of(context).textTheme.bodyMedium,
          onChanged: (v) => setState(() => _sort = v ?? _sort),
          items: [
            for (final s in LotSort.values)
              DropdownMenuItem(value: s, child: Text(s.label))
          ],
        ),
      ]),
      if (_sort == LotSort.near)
        Text('${state.home!.shortName} 기준 직선거리예요.',
            style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 8),
      if (lots.isEmpty)
        const Panel(child: Text('조건에 맞는 주차장이 없어요. 검색어나 필터를 바꿔 보세요.')),
      for (final lot in lots)
        LotTile(
            lot: lot,
            state: state,
            distanceKm:
                _sort == LotSort.near ? distanceKm(state.home, lot) : null),
    ]);
    final map =
        _LotMap(lots: lots, state: state, height: widget.wide ? 560 : 260);
    if (!widget.wide) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [map, const SizedBox(height: 16), list]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: list),
      const SizedBox(width: 24),
      Expanded(child: map),
    ]);
  }
}

class _LotMap extends StatelessWidget {
  const _LotMap(
      {required this.lots, required this.state, required this.height});

  final List<Lot> lots;
  final AppState state;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: const [
                LatLng(37.5857, 126.8183),
                LatLng(37.5101, 127.1200),
              ],
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
            ),
            interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all &
                    ~InteractiveFlag.rotate &
                    ~InteractiveFlag.scrollWheelZoom),
          ),
          children: [
            TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'org.bootcamp.nanji_flutter'),
            MarkerLayer(markers: [
              for (final lot in lots.where((l) => l.point != null))
                Marker(
                  point: lot.point!,
                  width: lot.shortName.length > 2 ? 54 : 42,
                  height: 27,
                  child: Semantics(
                    button: true,
                    label:
                        '${lot.name} ${lot.level.label}, 빈자리 ${lot.free ?? '확인 필요'}',
                    child: GestureDetector(
                      onTap: () => showLotDetail(context, lot, state),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: lot.level.color,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: Colors.white, width: 2)),
                        child: Center(
                            child: Text(lot.shortName,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600))),
                      ),
                    ),
                  ),
                ),
            ]),
            RichAttributionWidget(attributions: [
              TextSourceAttribution('OpenStreetMap contributors',
                  onTap: () => launchUrl(
                      Uri.parse('https://www.openstreetmap.org/copyright')))
            ]),
          ],
        ),
      ),
    );
  }
}
