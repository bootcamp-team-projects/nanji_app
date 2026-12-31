import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/congestion.dart';
import '../models/lot.dart';
import '../theme.dart';

String clock(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String comma(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

/// 화면을 나누는 회색 띠. 카드 대신 구획으로 정보를 묶습니다.
class Band extends StatelessWidget {
  const Band({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: 8, color: context.c.band);
}

class Section extends StatelessWidget {
  const Section(
      {super.key,
      this.title,
      this.note,
      this.action,
      this.onAction,
      required this.children});

  final String? title;
  final String? note;
  final String? action;
  final VoidCallback? onAction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null)
            Row(children: [
              Expanded(
                  child: Semantics(
                      header: true,
                      child: Text(title!, style: context.text.titleLarge))),
              if (action != null)
                InkWell(
                  onTap: onAction,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Text(action!, style: context.text.bodySmall),
                      Icon(Icons.chevron_right, size: 18, color: context.c.sub)
                    ]),
                  ),
                ),
            ]),
          if (note != null)
            Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(note!, style: context.text.bodySmall)),
          if (title != null) const SizedBox(height: 10),
          ...children,
        ]),
      );
}

class LevelText extends StatelessWidget {
  const LevelText(this.level, {super.key, this.size = 15});

  final Congestion level;
  final double size;

  @override
  Widget build(BuildContext context) => Text(level.label,
      style: TextStyle(
          color: context.c.level(level),
          fontWeight: FontWeight.w700,
          fontSize: size));
}

class RateBar extends StatelessWidget {
  const RateBar(
      {super.key, required this.rate, required this.level, this.height = 6});

  final double? rate;
  final Congestion level;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        label: rate == null ? '점유율 정보 없음' : '점유율 ${(rate! * 100).round()}퍼센트',
        child: LinearProgressIndicator(
            value: rate ?? 0,
            minHeight: height,
            borderRadius: BorderRadius.circular(2),
            color: context.c.level(level),
            backgroundColor: context.c.line),
      );
}

class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.strong = false});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
            color: strong ? context.c.primarySoft : context.c.band,
            borderRadius: BorderRadius.circular(4)),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: strong
                    ? (Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : context.c.primary)
                    : context.c.sub)),
      );
}

class Notice extends StatelessWidget {
  const Notice(this.message, {super.key, this.action, this.onAction});

  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
        color: context.c.warningSoft,
        padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(children: [
          Expanded(
              child: Text(message,
                  style: context.text.bodySmall!
                      .copyWith(color: context.c.warningText))),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

/// 항목 이름과 값을 한 줄로 보여 주는 표.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: 78,
                child: Text(label,
                    style: context.text.bodyMedium!
                        .copyWith(color: context.c.sub))),
            Expanded(
                child: Text(value,
                    style: context.text.bodyMedium!.copyWith(
                        color: onTap == null
                            ? null
                            : (Theme.of(context).brightness == Brightness.dark
                                ? context.c.primary
                                : context.c.primary)))),
          ]),
        ),
      );
}

Future<void> openLink(BuildContext context, Uri uri) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('연결할 앱을 찾지 못했습니다.')));
  }
}

Uri directionsUri(Lot lot) => lot.point == null
    ? Uri.https('map.kakao.com', '/', {'q': '${lot.name} 주차장'})
    : Uri.parse(
        'https://map.kakao.com/link/to/${Uri.encodeComponent('${lot.name} 주차장')},${lot.lat},${lot.lng}');
