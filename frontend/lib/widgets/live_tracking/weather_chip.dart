import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show Distance, LatLng, LengthUnit;

import '../../services/weather_service.dart';

/// Frosted-glass weather pill for the live map.
///
/// Shows an animated icon + temperature; tap to expand for condition,
/// feels-like, wind and humidity. Fetches from Open-Meteo for [location],
/// refreshing every 15 min or after moving more than 500 m.
class WeatherChip extends StatefulWidget {
  final LatLng? location;

  /// Pre-filled reading; skips the network. For tests and previews.
  @visibleForTesting
  final WeatherNow? initialWeather;

  /// Starts expanded. For tests and previews.
  @visibleForTesting
  final bool initiallyExpanded;

  const WeatherChip({super.key, required this.location, this.initialWeather, this.initiallyExpanded = false});

  @override
  State<WeatherChip> createState() => _WeatherChipState();
}

class _WeatherChipState extends State<WeatherChip> with SingleTickerProviderStateMixin {
  static const _refreshEvery = Duration(minutes: 15);
  static const _refetchDistanceM = 500.0;

  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 6));
  WeatherNow? _weather;
  LatLng? _fetchedAt;
  int _request = 0;
  DateTime? _retryAfter;
  bool _expanded = false;
  Timer? _timer;
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    _weather = widget.initialWeather;
    _expanded = widget.initiallyExpanded;
    if (_weather != null) return;
    _maybeFetch(force: true);
    _timer = Timer.periodic(_refreshEvery, (_) => _maybeFetch(force: true));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the OS "reduce motion" setting.
    if (MediaQuery.of(context).disableAnimations) {
      _anim.stop();
      _anim.value = 0.25;
    } else if (!_anim.isAnimating) {
      _anim.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant WeatherChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.location == oldWidget.location) return;
    final last = _fetchedAt;
    final next = widget.location;
    if (last != null && next != null &&
        const Distance().as(LengthUnit.Meter, last, next) < _refetchDistanceM) {
      return;
    }
    _weather = null;
    _fetchedAt = null;
    _retryAfter = null;
    _maybeFetch();
  }

  Future<void> _maybeFetch({bool force = false}) async {
    final loc = widget.location;
    if (loc == null || widget.initialWeather != null) return;
    if (_retryAfter?.isAfter(DateTime.now()) ?? false) return;
    if (!force && _fetchedAt != null &&
        const Distance().as(LengthUnit.Meter, _fetchedAt!, loc) < _refetchDistanceM) {
      return;
    }
    final request = ++_request;
    final w = await WeatherService.fetch(loc.latitude, loc.longitude);
    if (!mounted || request != _request || widget.location == null) return;
    if (w == null) {
      _retryAfter = DateTime.now().add(const Duration(minutes: 1));
      _retry?.cancel();
      _retry = Timer(const Duration(minutes: 1), () => _maybeFetch());
      return;
    }
    _retryAfter = null;
    setState(() {
      _weather = w;
      _fetchedAt = loc;
    });
  }

  @override
  void dispose() {
    _retry?.cancel();
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = _weather;
    // Nothing until the first reading lands, then a springy entrance.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 550),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.6, end: 1.0).animate(a), alignment: Alignment.topRight, child: child),
      ),
      child: w == null ? const SizedBox.shrink(key: ValueKey('empty')) : _buildChip(context, w),
    );
  }

  Widget _buildChip(BuildContext context, WeatherNow w) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _accentFor(w);
    final textColor = isDark ? Colors.white : Colors.black87;
    final subColor = isDark ? Colors.white60 : Colors.black54;

    return Semantics(
      key: const ValueKey('chip'),
      button: true,
      label: 'Weather: ${w.label}, ${w.temperatureC.round()} degrees. Tap for details.',
      child: GestureDetector(
        onTap: () => setState(() => _expanded = !_expanded),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(accent.withValues(alpha: 0.18), isDark ? const Color(0xFF18212C) : Colors.white),
                    (isDark ? const Color(0xFF1E1E1E) : Colors.white).withValues(alpha: isDark ? 0.72 : 0.78),
                  ],
                ),
                border: Border.all(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.12)),
                boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 16, spreadRadius: -4)],
              ),
              padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topRight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: RepaintBoundary(
                            child: CustomPaint(painter: _WeatherIconPainter(w.kind, w.isDay, _anim, isDark)),
                          ),
                        ),
                        const SizedBox(width: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: w.temperatureC, end: w.temperatureC),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, _) => Text(
                            '${v.round()}°',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: textColor,
                                fontFeatures: const [ui.FontFeature.tabularFigures()]),
                          ),
                        ),
                        if (_expanded) ...[
                          const SizedBox(width: 8),
                          Flexible(child: Text(w.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor))),
                        ],
                      ],
                    ),
                    if (_expanded)
                      Padding(
                        padding: const EdgeInsets.only(left: 6, bottom: 4, top: 2),
                        child: Wrap(
                          spacing: 10,
                          children: [
                            _stat(Icons.thermostat, 'Feels ${w.feelsLikeC.round()}°', subColor),
                            _stat(Icons.air, '${w.windKmh.round()} km/h', subColor),
                            _stat(Icons.water_drop_outlined, '${w.humidity}%', subColor),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stat(IconData icon, String text, Color color) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(text, style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w500)),
        ],
      );

  static Color _accentFor(WeatherNow w) {
    switch (w.kind) {
      case WeatherKind.clear:
        return w.isDay ? const Color(0xFFFFB300) : const Color(0xFF7C8CFF);
      case WeatherKind.partlyCloudy:
        return w.isDay ? const Color(0xFFFFC94D) : const Color(0xFF8A96C8);
      case WeatherKind.cloudy:
      case WeatherKind.fog:
        return const Color(0xFF90A4AE);
      case WeatherKind.drizzle:
      case WeatherKind.rain:
        return const Color(0xFF42A5F5);
      case WeatherKind.snow:
        return const Color(0xFF80DEEA);
      case WeatherKind.thunder:
        return const Color(0xFF9575CD);
    }
  }
}

/// Hand-drawn animated weather glyphs. [anim] loops 0→1 every 6 s.
class _WeatherIconPainter extends CustomPainter {
  final WeatherKind kind;
  final bool isDay;
  final Animation<double> anim;
  final bool isDark;

  _WeatherIconPainter(this.kind, this.isDay, this.anim, this.isDark) : super(repaint: anim);

  static const _sun = Color(0xFFFFB300);
  Color get _moon => isDark ? const Color(0xFFE8EAF6) : const Color(0xFF4556A6);
  static const _rain = Color(0xFF42A5F5);
  static const _bolt = Color(0xFFFFD54F);

  Color get _cloud => isDark ? const Color(0xFFCFD8DC) : const Color(0xFF90A4AE);
  Color get _cloudBack => isDark ? const Color(0xFF78909C) : const Color(0xFFB0BEC5);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final s = size.width;
    switch (kind) {
      case WeatherKind.clear:
        isDay ? _paintSun(canvas, Offset(s * .5, s * .5), s * .2, t) : _paintMoon(canvas, size, t, s * .5, s * .5, s * .22);
        break;
      case WeatherKind.partlyCloudy:
        if (isDay) {
          _paintSun(canvas, Offset(s * .36, s * .36), s * .15, t);
        } else {
          _paintMoon(canvas, size, t, s * .36, s * .34, s * .16, stars: false);
        }
        _paintCloud(canvas, Offset(s * .58 + math.sin(t * 2 * math.pi) * s * .04, s * .62), s * .3, _cloud);
        break;
      case WeatherKind.cloudy:
        _paintCloud(canvas, Offset(s * .38 + math.sin(t * 2 * math.pi) * s * .05, s * .42), s * .24, _cloudBack);
        _paintCloud(canvas, Offset(s * .56 - math.sin(t * 2 * math.pi) * s * .05, s * .6), s * .3, _cloud);
        break;
      case WeatherKind.fog:
        _paintCloud(canvas, Offset(s * .5, s * .4), s * .28, _cloud);
        final p = Paint()
          ..color = _cloud.withValues(alpha: 0.85)
          ..strokeWidth = s * .055
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 2; i++) {
          final dx = math.sin((t + i * .5) * 2 * math.pi) * s * .08;
          final y = s * (.72 + i * .13);
          canvas.drawLine(Offset(s * .2 + dx, y), Offset(s * .8 + dx, y), p);
        }
        break;
      case WeatherKind.drizzle:
        _paintDrops(canvas, size, t, count: 3, speed: 2, len: .08);
        _paintCloud(canvas, Offset(s * .5, s * .42), s * .3, _cloud);
        break;
      case WeatherKind.rain:
        _paintDrops(canvas, size, t, count: 4, speed: 3, len: .14);
        _paintCloud(canvas, Offset(s * .5, s * .42), s * .3, _cloud);
        break;
      case WeatherKind.snow:
        _paintFlakes(canvas, size, t);
        _paintCloud(canvas, Offset(s * .5, s * .42), s * .3, _cloud);
        break;
      case WeatherKind.thunder:
        _paintDrops(canvas, size, t, count: 3, speed: 3, len: .12);
        _paintBolt(canvas, size, t);
        _paintCloud(canvas, Offset(s * .5, s * .4), s * .3, isDark ? const Color(0xFFB0BEC5) : const Color(0xFF78909C));
        break;
    }
  }

  void _paintSun(Canvas canvas, Offset c, double r, double t) {
    final pulse = 0.5 + 0.5 * math.sin(t * 4 * math.pi);
    canvas.drawCircle(
      c,
      r * (2.0 + 0.35 * pulse),
      Paint()
        ..shader = RadialGradient(colors: [_sun.withValues(alpha: 0.45), _sun.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: c, radius: r * 2.4)),
    );
    final ray = Paint()
      ..color = _sun
      ..strokeWidth = r * .28
      ..strokeCap = StrokeCap.round;
    final rot = t * 2 * math.pi / 3; // one turn every 18 s: calm, not spinny
    for (var i = 0; i < 8; i++) {
      final a = rot + i * math.pi / 4;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * r * 1.45, c + dir * r * (1.85 + .12 * pulse), ray);
    }
    canvas.drawCircle(c, r, Paint()..color = _sun);
  }

  void _paintMoon(Canvas canvas, Size size, double t, double cx, double cy, double r, {bool stars = true}) {
    final c = Offset(cx, cy);
    canvas.drawCircle(
      c,
      r * 2,
      Paint()
        ..shader = RadialGradient(colors: [_moon.withValues(alpha: 0.35), _moon.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: c, radius: r * 2)),
    );
    final moon = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final bite = Path()..addOval(Rect.fromCircle(center: c + Offset(r * .55, -r * .35), radius: r * .85));
    canvas.drawPath(Path.combine(PathOperation.difference, moon, bite), Paint()..color = _moon);
    if (!stars) return;
    final s = size.width;
    const pts = [Offset(.78, .2), Offset(.86, .55), Offset(.2, .78)];
    for (var i = 0; i < pts.length; i++) {
      final a = (0.5 + 0.5 * math.sin((t * 3 + i / 3) * 2 * math.pi)).clamp(0.15, 1.0);
      canvas.drawCircle(Offset(pts[i].dx * s, pts[i].dy * s), s * .035, Paint()..color = _moon.withValues(alpha: a));
    }
  }

  /// Fluffy cloud centred on [c] with half-width [w].
  void _paintCloud(Canvas canvas, Offset c, double w, Color color) {
    final h = w * .62;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, h * .25), width: w * 2, height: h), Radius.circular(h / 2)))
      ..addOval(Rect.fromCircle(center: c + Offset(-w * .35, -h * .05), radius: w * .45))
      ..addOval(Rect.fromCircle(center: c + Offset(w * .25, -h * .25), radius: w * .6));
    canvas.drawShadow(path, Colors.black, 1.5, false);
    canvas.drawPath(path, Paint()..color = color);
  }

  void _paintDrops(Canvas canvas, Size size, double t, {required int count, required int speed, required double len}) {
    final s = size.width;
    final p = Paint()
      ..color = _rain
      ..strokeWidth = s * .05
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final phase = (t * speed + i / count) % 1.0;
      final x = s * (.3 + .4 * i / math.max(1, count - 1)) - phase * s * .06;
      final y = s * (.55 + phase * .4);
      p.color = _rain.withValues(alpha: (1 - phase).clamp(0.0, 1.0));
      canvas.drawLine(Offset(x, y), Offset(x - s * .03, y + s * len), p);
    }
  }

  void _paintFlakes(Canvas canvas, Size size, double t) {
    final s = size.width;
    for (var i = 0; i < 4; i++) {
      final phase = (t * 1.5 + i / 4) % 1.0;
      final x = s * (.28 + .15 * i) + math.sin((phase + i) * 2 * math.pi) * s * .04;
      final y = s * (.58 + phase * .38);
      canvas.drawCircle(Offset(x, y), s * .04, Paint()..color = (isDark ? Colors.white : const Color(0xFF4FC3F7)).withValues(alpha: (1 - phase).clamp(0.0, 1.0)));
    }
  }

  void _paintBolt(Canvas canvas, Size size, double t) {
    // Two quick flashes per loop, dark the rest of the time.
    final f = (t * 2) % 1.0;
    final a = f < .06 ? 1.0 : (f < .12 ? .25 : (f < .18 ? 1.0 : 0.0));
    if (a == 0) return;
    final s = size.width;
    final bolt = Path()
      ..moveTo(s * .54, s * .5)
      ..lineTo(s * .42, s * .74)
      ..lineTo(s * .52, s * .74)
      ..lineTo(s * .44, s * .96)
      ..lineTo(s * .64, s * .66)
      ..lineTo(s * .53, s * .66)
      ..lineTo(s * .62, s * .5)
      ..close();
    canvas.drawPath(bolt, Paint()..color = _bolt.withValues(alpha: a));
  }

  @override
  bool shouldRepaint(covariant _WeatherIconPainter old) =>
      old.kind != kind || old.isDay != isDay || old.isDark != isDark;
}
