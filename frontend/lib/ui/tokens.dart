import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Every colour the app uses. A theme extension, so a dark set can be added
/// later without touching a single screen.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.ink,
    required this.sub,
    required this.line,
    required this.lineStrong,
    required this.soft,
    required this.accent,
    required this.onAccent,
    required this.go,
    required this.goSoft,
    required this.bad,
    required this.badSoft,
    required this.shade,
  });

  final Color bg, ink, sub, line, lineStrong, soft, accent, onAccent, go, goSoft, bad, badSoft, shade;

  static const light = Palette(
    bg: Color(0xFFFFFFFF),
    ink: Color(0xFF000000),
    sub: Color(0xFF5E5E5E),
    line: Color(0xFFE4E4E4),
    lineStrong: Color(0xFFCFCFCF),
    soft: Color(0xFFF2F2F2),
    accent: Color(0xFF000000),
    onAccent: Color(0xFFFFFFFF),
    go: Color(0xFF0B7A4B),
    goSoft: Color(0xFFE0F1E8),
    bad: Color(0xFFC22B1B),
    badSoft: Color(0xFFFBE9E6),
    shade: Color(0x80000000),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      bg: mix(bg, other.bg),
      ink: mix(ink, other.ink),
      sub: mix(sub, other.sub),
      line: mix(line, other.line),
      lineStrong: mix(lineStrong, other.lineStrong),
      soft: mix(soft, other.soft),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      go: mix(go, other.go),
      goSoft: mix(goSoft, other.goSoft),
      bad: mix(bad, other.bad),
      badSoft: mix(badSoft, other.badSoft),
      shade: mix(shade, other.shade),
    );
  }
}

extension PaletteOf on BuildContext {
  Palette get c => Theme.of(this).extension<Palette>() ?? Palette.light;
}

/// Corner sizes. Controls, cards and sheets each have one.
abstract final class Corner {
  static const control = 14.0;
  static const card = 20.0;
  static const sheet = 28.0;
}

/// Space between the screen edge and its content.
const double kGutter = 18;

/// Text styles. [w] is the exact weight, since the font is variable.
abstract final class T {
  static const family = 'HankenGrotesk';

  static TextStyle of(
    double size,
    double w, {
    Color? color,
    double height = 1.3,
    double track = 0,
    bool figures = false,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: FontWeight.values[((w / 100).round() - 1).clamp(0, 8)],
    fontVariations: [FontVariation('wght', w)],
    height: height,
    letterSpacing: size * track,
    color: color,
    fontFeatures: figures ? const [FontFeature.tabularFigures()] : null,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static final hero = of(38, 750, height: 1.06, track: -.03);
  static final title = of(34, 750, height: 1.08, track: -.03);
  static final heading = of(28, 750, height: 1.12, track: -.03);
  static final section = of(18, 700, height: 1.2);
  static final strong = of(17, 700, height: 1.25);
  static final body = of(17, 450, height: 1.35);
  static final note = of(15, 450);
  static final small = of(14, 450);
  static final button = of(18, 700, height: 1.2);

  /// Fares, times and counts: figures that keep their width while changing.
  static TextStyle figure(double size, {Color? color}) =>
      of(size, 750, height: 1, track: -.03, figures: true, color: color);
}

ThemeData ridifyTheme() {
  const c = Palette.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: T.family,
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.light(
      primary: c.ink,
      onPrimary: c.bg,
      secondary: c.ink,
      onSecondary: c.bg,
      surface: c.bg,
      onSurface: c.ink,
      onSurfaceVariant: c.sub,
      error: c.bad,
      outline: c.lineStrong,
      outlineVariant: c.line,
      surfaceContainerHighest: c.soft,
      surfaceContainerHigh: c.bg,
      surfaceTint: Colors.transparent,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
  );
  return base.copyWith(
    extensions: const [c],
    iconTheme: IconThemeData(color: c.ink),
    dividerColor: c.line,
    textTheme: base.textTheme.apply(fontFamily: T.family, bodyColor: c.ink, displayColor: c.ink),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.ink,
      selectionColor: const Color(0x26000000),
      selectionHandleColor: c.ink,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.ink),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.sheet)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: c.bg,
      hourMinuteColor: c.soft,
      hourMinuteTextColor: c.ink,
      dialBackgroundColor: c.soft,
      dialHandColor: c.ink,
      dayPeriodColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? c.ink : c.soft),
      dayPeriodTextColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? c.bg : c.ink),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.sheet)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.ink, textStyle: T.strong),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: T.of(16, 600, color: c.bg),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.control)),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 14),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.sheet)),
      titleTextStyle: T.of(24, 750, color: c.ink, height: 1.15, track: -.02),
      contentTextStyle: T.of(16, 450, color: c.sub, height: 1.4),
    ),
  );
}
