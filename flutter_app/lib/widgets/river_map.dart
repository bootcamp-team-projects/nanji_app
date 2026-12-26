import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../models/lot.dart';
import '../theme.dart';
import 'common.dart';

/// 11개 공원을 실제 위치에 맞춰 놓은 한강 약도.
/// 지도 서버 없이 그려서 연결이 느려도 바로 보입니다.
class RiverMap extends StatelessWidget {
  const RiverMap(
      {super.key,
      required this.lots,
      required this.selectedId,
      required this.isNorth,
      required this.onSelect});

  final List<Lot> lots;
  final String? selectedId;
  final bool Function(Lot lot) isNorth;
  final ValueChanged<String> onSelect;

  static const _west = 126.805,
      _east = 127.135,
      _top = 37.592,
      _bottom = 37.505;
  static const _labelSpace = 44.0;

  /// 이웃한 이름이 겹치지 않도록 좌우로 조금 옮긴 값
  static const _shift = {
    '양화': -9.0,
    '여의도': 9.0,
    '반포': -4.0,
    '잠원': 5.0,
    '망원': 3.0,
    '난지': -3.0
  };

  static double heightFor(double width) => width * .33 + _labelSpace * 2;

  static Offset _project(LatLng p, Size size) => Offset(
        (p.longitude - _west) / (_east - _west) * size.width,
        _labelSpace +
            (_top - p.latitude) /
                (_top - _bottom) *
                (size.height - _labelSpace * 2),
      );

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: LayoutBuilder(builder: (context, box) {
          final size = Size(box.maxWidth, heightFor(box.maxWidth));
          return SizedBox.fromSize(
            size: size,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                  child: CustomPaint(painter: _RiverPainter(context.c.river))),
              for (final lot
                  in lots.where((l) => l.point != null && l.region.isNotEmpty))
                _stop(context, lot, size),
            ]),
          );
        }),
      );

  Widget _stop(BuildContext context, Lot lot, Size size) {
    final c = context.c;
    final at = _project(lot.point!, size);
    final selected = lot.id == selectedId;
    final above = isNorth(lot);
    const width = 46.0;
    final left = (at.dx - width / 2 + (_shift[lot.region] ?? 0))
        .clamp(2.0, size.width - width - 2);
    final label = Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
          color: selected ? c.primary : null,
          borderRadius: BorderRadius.circular(4)),
      child: Column(children: [
        Text(lot.region,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: TextStyle(
                fontSize: 12,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : c.text)),
        Text(lot.free == null ? '확인' : comma(lot.free!),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
                fontSize: 12,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : c.level(lot.level))),
      ]),
    );
    return Stack(children: [
      Positioned(
        left: at.dx - 6,
        top: at.dy - 6,
        child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: c.level(lot.level),
                shape: BoxShape.circle,
                border: Border.all(color: c.surface, width: 2))),
      ),
      Positioned(
        left: left,
        top: above ? at.dy - 42 : at.dy - 6,
        width: width,
        child: Semantics(
          button: true,
          selected: selected,
          label:
              '${lot.name}, ${lot.free == null ? '확인 필요' : '빈자리 ${lot.free}면, ${lot.level.label}'}',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(lot.id),
            child: Padding(
                padding: EdgeInsets.only(
                    bottom: above ? 14 : 4, top: above ? 0 : 14),
                child: Center(child: label)),
          ),
        ),
      ),
    ]);
  }
}

class _RiverPainter extends CustomPainter {
  const _RiverPainter(this.color);

  final Color color;

  /// 강 중심선을 따라간 대략적인 좌표(위도, 경도)
  static const _course = [
    LatLng(37.603, 126.790), LatLng(37.592, 126.822), LatLng(37.575, 126.857),
    LatLng(37.556, 126.886), //
    LatLng(37.545, 126.900), LatLng(37.539, 126.922), LatLng(37.530, 126.940),
    LatLng(37.517, 126.957), //
    LatLng(37.511, 126.978), LatLng(37.514, 126.996), LatLng(37.527, 127.011),
    LatLng(37.536, 127.022), //
    LatLng(37.537, 127.036), LatLng(37.530, 127.056), LatLng(37.524, 127.070),
    LatLng(37.523, 127.090), //
    LatLng(37.533, 127.103), LatLng(37.546, 127.112), LatLng(37.561, 127.127),
    LatLng(37.575, 127.150),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final points = [for (final p in _course) RiverMap._project(p, size)];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final mid = (points[i] + points[i + 1]) / 2;
      path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = (size.width * .032).clamp(11, 22),
      );
  }

  @override
  bool shouldRepaint(_RiverPainter old) => old.color != color;
}
