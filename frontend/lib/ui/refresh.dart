import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'motion.dart';
import 'tokens.dart';

/// A scrolling page that can be pulled down to refresh.
///
/// Pull and a small car rolls backwards with the finger, like a wind-up toy.
/// Let go and it drives while the app looks for news, then speeds off.
class RefreshPage extends StatelessWidget {
  const RefreshPage({
    super.key,
    required this.onRefresh,
    required this.slivers,
    this.controller,
    this.what = 'rides',
    this.top = 0,
  });

  final Future<void> Function() onRefresh;
  final List<Widget> slivers;
  final ScrollController? controller;

  /// What is being looked for, as in "Checking for new rides".
  final String what;

  /// Space to leave above the road, for screens that start under the clock.
  final double top;

  /// Never leaves the car driving for longer than this.
  static const patience = Duration(seconds: 10);

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
      decelerationRate: ScrollDecelerationRate.fast,
    ),
    slivers: [
      CupertinoSliverRefreshControl(
        refreshTriggerPullDistance: WindUpCar.trigger + top,
        refreshIndicatorExtent: WindUpCar.height + top,
        onRefresh: () => refreshNicely(onRefresh),
        builder: (context, mode, pulled, trigger, extent) =>
            WindUpCar(mode: mode, pulled: pulled, top: top, what: what),
      ),
      ...slivers,
    ],
  );
}

/// Gives a refresh long enough to be seen, and an end if nothing answers.
Future<void> refreshNicely(Future<void> Function() work) async {
  HapticFeedback.lightImpact();
  await Future.wait([
    work().timeout(RefreshPage.patience, onTimeout: () {}).catchError((Object _) {}),
    Future<void>.delayed(const Duration(milliseconds: 900)),
  ]);
}

class WindUpCar extends StatefulWidget {
  const WindUpCar({super.key, required this.mode, required this.pulled, required this.top, required this.what});
  final RefreshIndicatorMode mode;
  final double pulled;
  final double top;
  final String what;

  static const trigger = 118.0;
  static const height = 110.0;

  @override
  State<WindUpCar> createState() => _WindUpCarState();
}

class _WindUpCarState extends State<WindUpCar> with SingleTickerProviderStateMixin {
  static ui.Image? _sheet; // every wheel position, drawn once
  late final _clock = AnimationController.unbounded(vsync: this)..addListener(_drive);
  final _paint = ValueNotifier<_Car>(const _Car());
  Duration _last = Duration.zero;
  double _speed = 0;

  @override
  void initState() {
    super.initState();
    if (_sheet == null) _loadSheet();
  }

  Future<void> _loadSheet() async {
    final bytes = await rootBundle.load('assets/cars/refresh.webp');
    final frame = await (await ui.instantiateImageCodec(bytes.buffer.asUint8List())).getNextFrame();
    _sheet = frame.image;
    if (mounted) _paint.value = _paint.value.copy();
  }

  @override
  void didUpdateWidget(WindUpCar old) {
    super.didUpdateWidget(old);
    final m = widget.mode;
    if (m == RefreshIndicatorMode.drag || m == RefreshIndicatorMode.armed && old.mode == RefreshIndicatorMode.drag) {
      if (m == RefreshIndicatorMode.armed) HapticFeedback.mediumImpact();
      final x = -.5 * math.max(0.0, widget.pulled - widget.top);
      _paint.value = _paint.value.copy(x: x, roll: x, speed: 0);
    }
    if (m == RefreshIndicatorMode.refresh && old.mode != m) _start();
    if (m == RefreshIndicatorMode.done && old.mode != m) _leaving = true;
    if (m == RefreshIndicatorMode.inactive) _stop();
  }

  bool _leaving = false;

  void _start() {
    _leaving = false;
    if (Motion.calm(context) || _clock.isAnimating) return;
    _last = Duration.zero;
    _speed = 0;
    _clock.repeat(min: 0, max: 1, period: const Duration(seconds: 1));
  }

  void _stop() {
    _clock.stop();
    _leaving = false;
    _paint.value = const _Car();
  }

  void _drive() {
    final now = _clock.lastElapsedDuration ?? Duration.zero;
    final dt = math.min(.04, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (dt <= 0) return;
    _speed = _leaving ? _speed + 2600 * dt : math.min(300, _speed + 900 * dt);
    final p = _paint.value;
    // Springs forward to the middle, or away off the road
    final x = _leaving ? p.x + _speed * dt : p.x + (0 - p.x) * (1 - math.exp(-9 * dt));
    _paint.value = p.copy(x: x, roll: p.roll + _speed * dt, road: p.road + (_leaving ? 0 : _speed * dt), speed: _speed);
  }

  @override
  void dispose() {
    _clock.dispose();
    _paint.dispose();
    super.dispose();
  }

  String get _text => switch (widget.mode) {
    RefreshIndicatorMode.drag || RefreshIndicatorMode.inactive => 'Pull to refresh',
    RefreshIndicatorMode.armed => 'Checking for new ${widget.what}',
    RefreshIndicatorMode.refresh => 'Checking for new ${widget.what}',
    RefreshIndicatorMode.done => 'Up to date',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ClipRect(
      child: ColoredBox(
        color: c.soft,
        child: OverflowBox(
          alignment: Alignment.bottomCenter,
          minHeight: WindUpCar.height,
          maxHeight: WindUpCar.height,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(child: CustomPaint(painter: _CarPainter(_paint))),
              ),
              Positioned(
                left: 20,
                top: 9,
                child: Semantics(
                  liveRegion: true,
                  child: Swap(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _text,
                      key: ValueKey(_text),
                      style: T.of(15, 700, color: c.ink, height: 1.2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

@immutable
class _Car {
  const _Car({this.x = 0, this.roll = 0, this.road = 0, this.speed = 0, this.n = 0});
  final double x, roll, road, speed;
  final int n;
  _Car copy({double? x, double? roll, double? road, double? speed}) =>
      _Car(x: x ?? this.x, roll: roll ?? this.roll, road: road ?? this.road, speed: speed ?? this.speed, n: n + 1);
}

class _CarPainter extends CustomPainter {
  _CarPainter(this.car) : super(repaint: car);
  final ValueNotifier<_Car> car;

  static const _w = 228.0, _h = 64.0, _wheel = 15.3;

  @override
  void paint(Canvas canvas, Size size) {
    final k = car.value;
    canvas.drawRect(
      Rect.fromLTRB(0, size.height - 32, size.width, size.height),
      Paint()..color = const Color(0xFFD6D6D6),
    );
    final dash = Paint()..color = const Color(0xFFFFFFFF);
    for (var x = -(k.road % 44); x < size.width; x += 44) {
      canvas.drawRRect(RRect.fromLTRBR(x, size.height - 7, x + 24, size.height - 4, const Radius.circular(2)), dash);
    }
    final sheet = _WindUpCarState._sheet;
    if (sheet == null) return;
    // Twenty sharp wheel positions, then four blurred ones for speed
    final turn = (k.roll / _wheel / 1.256637) % 1;
    final i = k.speed > 160 ? 20 + (turn * 4).floor() % 4 : (turn * 20).floor() % 20;
    final cw = sheet.width / 4, ch = sheet.height / 6;
    canvas.drawImageRect(
      sheet,
      Rect.fromLTWH((i % 4) * cw, (i ~/ 4) * ch, cw, ch),
      Rect.fromLTWH((size.width - _w) / 2 + k.x, size.height - 11 - _h, _w, _h),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_CarPainter old) => old.car != car;
}
