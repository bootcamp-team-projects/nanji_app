import 'package:flutter/material.dart';

import '../main.dart';
import '../models/congestion.dart';

String clock(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String comma(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

class Panel extends StatelessWidget {
  const Panel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(20),
      this.color = Colors.white});

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: line)),
        child: child,
      );
}

class LevelBadge extends StatelessWidget {
  const LevelBadge(this.level, {super.key});

  final Congestion level;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
            color: level.background, borderRadius: BorderRadius.circular(8)),
        child: Text(level.label,
            style: TextStyle(
                color: level.color, fontWeight: FontWeight.w800, fontSize: 14)),
      );
}

class RateBar extends StatelessWidget {
  const RateBar(
      {super.key, required this.rate, required this.level, this.height = 8});

  final double? rate;
  final Congestion level;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        label: rate == null ? '점유율 정보 없음' : '점유율 ${(rate! * 100).round()}퍼센트',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: LinearProgressIndicator(
              value: rate ?? 0,
              minHeight: height,
              color: level.color,
              backgroundColor: const Color(0xffe6edf2)),
        ),
      );
}

class Notice extends StatelessWidget {
  const Notice(this.text,
      {super.key, this.icon = Icons.info_outline, this.action});

  final String text;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
            color: const Color(0xfffff6e3),
            borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, size: 18, color: const Color(0xff7a4b00)),
          const SizedBox(width: 9),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 13.5, height: 1.45, color: Color(0xff5c3900)))),
          if (action != null) action!,
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Expanded(
              child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
          if (trailing != null) trailing!,
        ]),
      );
}
