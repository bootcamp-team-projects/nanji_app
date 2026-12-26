import 'package:flutter/material.dart';

import 'models/congestion.dart';

/// 정부 디자인 시스템(KRDS 1.1.0)의 색상 토큰 중 앱에서 쓰는 값.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primarySoft,
    required this.onPrimary,
    required this.text,
    required this.sub,
    required this.line,
    required this.band,
    required this.surface,
    required this.river,
    required this.free,
    required this.normal,
    required this.busy,
    required this.full,
    required this.warningSoft,
    required this.warningText,
  });

  static const light = AppColors(
    primary: Color(0xff0b50d0),
    primarySoft: Color(0xffecf2fe),
    onPrimary: Colors.white,
    text: Color(0xff1e2124),
    sub: Color(0xff58616a),
    line: Color(0xffe6e8ea),
    band: Color(0xfff4f5f6),
    surface: Colors.white,
    river: Color(0xffd3ebfd),
    free: Color(0xff228738),
    normal: Color(0xff0b78cb),
    busy: Color(0xff9e6a00),
    full: Color(0xffde3412),
    warningSoft: Color(0xfffff3db),
    warningText: Color(0xff614100),
  );

  static const dark = AppColors(
    primary: Color(0xff4c87f6),
    primarySoft: Color(0xff052561),
    onPrimary: Color(0xff131416),
    text: Color(0xfff4f5f6),
    sub: Color(0xffb1b8be),
    line: Color(0xff33363d),
    band: Color(0xff131416),
    surface: Color(0xff1e2124),
    river: Color(0xff053961),
    free: Color(0xff3fa654),
    normal: Color(0xff2098f3),
    busy: Color(0xffc78500),
    full: Color(0xfff05f42),
    warningSoft: Color(0xff422c00),
    warningText: Color(0xffffe0a3),
  );

  final Color primary,
      primarySoft,
      onPrimary,
      text,
      sub,
      line,
      band,
      surface,
      river;
  final Color free, normal, busy, full, warningSoft, warningText;

  Color level(Congestion level) => switch (level) {
        Congestion.free => free,
        Congestion.normal => normal,
        Congestion.busy => busy,
        Congestion.full => full,
        Congestion.unknown => sub,
      };

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < .5 ? this : other ?? this;
}

extension AppThemeContext on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
}

ThemeData buildTheme(AppColors c, Brightness brightness) {
  TextStyle style(double size, FontWeight weight, Color color, double height) =>
      TextStyle(
          fontFamily: 'Pretendard',
          fontSize: size,
          fontWeight: weight,
          color: color,
          height: height,
          letterSpacing: -.2);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Pretendard',
    colorScheme: ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: brightness,
        primary: c.primary,
        onPrimary: c.onPrimary,
        surface: c.surface,
        onSurface: c.text,
        outline: c.line),
    scaffoldBackgroundColor: c.surface,
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    splashFactory: InkRipple.splashFactory,
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            foregroundColor: c.onPrimary,
            minimumSize: const Size(0, 48),
            shape: shape,
            textStyle: style(16, FontWeight.w600, c.onPrimary, 1.3))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            foregroundColor: c.text,
            side: BorderSide(color: c.line),
            minimumSize: const Size(0, 48),
            shape: shape,
            textStyle: style(16, FontWeight.w600, c.text, 1.3))),
    bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)))),
    textTheme: TextTheme(
      displaySmall: style(40, FontWeight.w700, c.text, 1.1),
      headlineSmall: style(22, FontWeight.w700, c.text, 1.35),
      titleLarge: style(18, FontWeight.w700, c.text, 1.4),
      titleMedium: style(16, FontWeight.w600, c.text, 1.4),
      bodyLarge: style(16, FontWeight.w400, c.text, 1.5),
      bodyMedium: style(15, FontWeight.w400, c.text, 1.5),
      bodySmall: style(13.5, FontWeight.w400, c.sub, 1.45),
    ),
    extensions: [c],
  );
}
