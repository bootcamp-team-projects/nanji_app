import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/congestion.dart';
import '../models/lot.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lot_panel.dart';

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

class LotsScreen extends StatefulWidget {
  const LotsScreen({super.key, required this.state, required this.wide});

  final AppState state;
  final bool wide;

  @override
  State<LotsScreen> createState() => _LotsScreenState();
}

class _LotsScreenState extends State<LotsScreen> {
  final _search = TextEditingController();
  LotSort _sort = LotSort.comfortable;
  bool _onlyFree = false;
  bool _map = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final c = context.c;
    final lots = searchLots(state.lots,
        query: _search.text,
        onlyFree: _onlyFree,
        sort: _sort,
        from: state.home);
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: c.line));
    final list = Section(children: [
      Row(children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: '공원 이름',
              isDense: true,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: '검색어 지우기',
                      onPressed: () => setState(_search.clear),
                      icon: const Icon(Icons.close)),
              enabledBorder: border,
              border: border,
            ),
          ),
        ),
        if (!widget.wide) ...[
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => setState(() => _map = !_map),
            icon: Icon(_map ? Icons.list : Icons.map_outlined, size: 20),
            label: Text(_map ? '목록' : '지도'),
          ),
        ],
      ]),
      const SizedBox(height: 4),
      Row(children: [
        Text('${lots.length}곳', style: context.text.bodySmall),
        const Spacer(),
        InkWell(
          onTap: () => setState(() => _onlyFree = !_onlyFree),
          child: Row(children: [
            Checkbox(
                value: _onlyFree,
                onChanged: (v) => setState(() => _onlyFree = v ?? false),
                visualDensity: VisualDensity.compact),
            Text('여유·보통만',
                style: context.text.bodySmall!.copyWith(color: c.text)),
          ]),
        ),
        const SizedBox(width: 12),
        DropdownButton<LotSort>(
          value: _sort,
          underline: const SizedBox.shrink(),
          style: context.text.bodySmall!.copyWith(color: c.text),
          onChanged: (v) => setState(() => _sort = v ?? _sort),
          items: [
            for (final s in LotSort.values)
              DropdownMenuItem(value: s, child: Text(s.label))
          ],
        ),
      ]),
      if (_sort == LotSort.near)
        Text('${state.home!.shortName} 기준 직선거리입니다.',
            style: context.text.bodySmall),
      if (_map && !widget.wide) ...[
        const SizedBox(height: 8),
        _LotMap(lots: lots, state: state, height: 460)
      ],
      if (!_map || widget.wide) ...[
        if (lots.isEmpty)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('조건에 맞는 주차장이 없습니다.'))),
        for (final (i, lot) in lots.indexed) ...[
          if (i > 0) const Divider(),
          LotRow(
              lot: lot,
              distance:
                  _sort == LotSort.near ? distanceKm(state.home, lot) : null,
              onTap: () => showLot(context, lot, state)),
        ],
      ],
    ]);
    if (!widget.wide) return list;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: list),
      Expanded(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 20, 20, 20),
              child: _LotMap(lots: lots, state: state, height: 600))),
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
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: height,
          child: FlutterMap(
            options: MapOptions(
              initialCameraFit: CameraFit.coordinates(
                  coordinates: const [
                    LatLng(37.5857, 126.8183),
                    LatLng(37.5101, 127.1200)
                  ],
                  padding:
                      const EdgeInsets.symmetric(horizontal: 36, vertical: 24)),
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
                      label: '${lot.name} ${lot.level.label}',
                      child: GestureDetector(
                        onTap: () => showLot(context, lot, state),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                              color: context.c.level(lot.level),
                              borderRadius: BorderRadius.circular(4),
                              border:
                                  Border.all(color: Colors.white, width: 1.5)),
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
                    onTap: () => openLink(context,
                        Uri.parse('https://www.openstreetmap.org/copyright')))
              ]),
            ],
          ),
        ),
      );
}
