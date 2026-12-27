import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'motion.dart';
import 'tokens.dart';

enum PullStage {
  /// Nothing is going on.
  idle,

  /// A finger is pulling, not far enough yet.
  pulling,

  /// Far enough: letting go refreshes.
  ready,

  /// Looking for news.
  working,

  /// Got an answer, closing again.
  done,

  /// Closing without an answer.
  failed,
}

/// What a pull is doing right now.
class PullState {
  /// How far down the content is, whatever keeps it there.
  final drop = ValueNotifier<double>(0);
  final stage = ValueNotifier(PullStage.idle);

  void dispose() {
    drop.dispose();
    stage.dispose();
  }
}

/// A scrolling page that can be pulled down to refresh.
///
/// The content follows the finger, refreshing starts when it lets go, and one
/// spring carries it to where it waits and back up. The scroll position itself
/// is never adjusted halfway, which is what makes other pulls stutter.
class PullArea extends StatefulWidget {
  const PullArea({
    super.key,
    required this.onRefresh,
    required this.slivers,
    required this.room,
    required this.trigger,
    required this.behind,
    this.controller,
    this.state,
  });

  /// Gives back false when there was no answer.
  final Future<bool> Function() onRefresh;
  final List<Widget> slivers;

  /// How far down the content waits while refreshing.
  final double room;

  /// How far it must be pulled for letting go to count.
  final double trigger;

  /// What shows in the space above the content.
  final Widget Function(BuildContext context, PullState pull) behind;
  final ScrollController? controller;
  final PullState? state;

  @override
  State<PullArea> createState() => _PullAreaState();
}

class _PullAreaState extends State<PullArea> with SingleTickerProviderStateMixin {
  late final ScrollController _scroll = widget.controller ?? ScrollController();
  late final PullState _pull = widget.state ?? PullState();

  /// Holds the content down without the finger's help.
  late final AnimationController _hold;
  bool _dragging = false, _handing = false;
  late final _physics = _LightPull(parent: const AlwaysScrollableScrollPhysics(), locked: () => _busy);

  @override
  void initState() {
    super.initState();
    _hold = AnimationController.unbounded(vsync: this, value: 0)..addListener(_moved);
    _scroll.addListener(_moved);
  }

  @override
  void dispose() {
    _scroll.removeListener(_moved);
    _hold.dispose();
    if (widget.controller == null) _scroll.dispose();
    if (widget.state == null) _pull.dispose();
    super.dispose();
  }

  double get _pulled => _scroll.hasClients ? math.max(0, -_scroll.offset) : 0;
  bool get _busy => _pull.stage.value.index >= PullStage.working.index;

  void _moved() {
    if (_handing) return;
    _pull.drop.value = math.max(0, _hold.value) + _pulled;
    if (_busy) return;
    final p = _pulled, was = _pull.stage.value;
    if (!_dragging) {
      if (p == 0) _pull.stage.value = PullStage.idle;
      return;
    }
    // A little slack, so it doesn't flicker right at the edge
    final far = p >= widget.trigger - (was == PullStage.ready ? 14 : 0);
    _pull.stage.value = far ? PullStage.ready : (p > 0 ? PullStage.pulling : PullStage.idle);
    if (far && was != PullStage.ready) HapticFeedback.mediumImpact();
  }

  bool _heard(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is ScrollUpdateNotification && n.dragDetails != null) {
      _dragging = true;
    } else if (_dragging && (n is ScrollUpdateNotification || n is ScrollEndNotification)) {
      _dragging = false;
      // Before the next picture, but not in the middle of this news
      if (_pull.stage.value == PullStage.ready) scheduleMicrotask(_refresh);
    }
    return false;
  }

  TickerFuture _spring(double to) => _hold.animateWith(
    SpringSimulation(SpringDescription.withDampingRatio(mass: 1, stiffness: 210), _hold.value, to, 0, snapToEnd: true),
  );

  Future<void> _refresh() async {
    if (!mounted || _busy) return;
    _pull.stage.value = PullStage.working;
    // From here the spring holds what the finger held, at the same height
    final from = _pulled;
    _handing = true;
    if (from > 0) _scroll.jumpTo(0);
    _hold.value = from;
    _handing = false;
    _moved();
    _spring(widget.room);
    final ok = await widget.onRefresh();
    if (!mounted) return;
    _pull.stage.value = ok ? PullStage.done : PullStage.failed;
    // Long enough to read how it went
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;
    try {
      await _spring(0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    _hold.value = 0;
    _pull.stage.value = PullStage.idle;
    _moved();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Stack(
      fit: StackFit.expand,
      children: [
        Align(alignment: Alignment.topCenter, child: widget.behind(context, _pull)),
        AnimatedBuilder(
          animation: _hold,
          builder: (context, child) => Transform.translate(offset: Offset(0, math.max(0, _hold.value)), child: child),
          child: RepaintBoundary(
            child: NotificationListener<ScrollNotification>(
              onNotification: _heard,
              child: CustomScrollView(controller: _scroll, physics: _physics, slivers: widget.slivers),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Bounces like every iPhone list, but gives way more easily at the start.
class _LightPull extends BouncingScrollPhysics {
  const _LightPull({super.parent, required this.locked});

  /// While a refresh is running, pulling again does nothing. It used to add up
  /// with the space already held open and throw the page down the screen.
  final ValueGetter<bool> locked;

  @override
  _LightPull applyTo(ScrollPhysics? ancestor) => _LightPull(parent: buildParent(ancestor), locked: locked);

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      offset > 0 && position.pixels <= position.minScrollExtent && locked()
      ? 0
      : super.applyPhysicsToUserOffset(position, offset);

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) =>
      value < position.minScrollExtent && value < position.pixels && locked()
      ? value - math.max(position.minScrollExtent, math.min(position.pixels, position.minScrollExtent))
      : super.applyBoundaryConditions(position, value);

  @override
  double frictionFactor(double overscrollFraction) => .7 * math.pow(1 - overscrollFraction, 2).toDouble();
}

/// A list with the wind-up car.
///
/// Pull and a small car rolls backwards with the finger, like a wind-up toy.
/// Let go and it drives while the app looks for news, then speeds off.
class RefreshPage extends StatelessWidget {
  const RefreshPage({super.key, required this.onRefresh, required this.slivers, this.controller, this.top = 0});

  /// May give back false to say there was no answer.
  final Future<void> Function() onRefresh;
  final List<Widget> slivers;
  final ScrollController? controller;

  /// Space to leave above the road, for screens that start under the clock.
  final double top;

  /// Never leaves the car driving for longer than this.
  static const patience = Duration(seconds: 10);

  @override
  Widget build(BuildContext context) => PullArea(
    controller: controller,
    onRefresh: () => refreshNicely(onRefresh),
    room: WindUpCar.height + top,
    trigger: WindUpCar.height + top - 26,
    behind: (context, pull) => WindUpCar(pull: pull, top: top),
    slivers: slivers,
  );
}

/// Gives a refresh long enough to be seen, and an end if nothing answers.
Future<bool> refreshNicely(Future<void> Function() work) async {
  HapticFeedback.lightImpact();
  final seen = Future<void>.delayed(const Duration(milliseconds: 700));
  var ok = true;
  try {
    // Most callers say nothing; false means there was no answer
    final Object? said = await (work() as Future<Object?>).timeout(RefreshPage.patience, onTimeout: () => false);
    ok = said != false;
  } catch (e) {
    debugPrint('Refresh: $e');
    ok = false;
  }
  await seen;
  return ok;
}

class WindUpCar extends StatefulWidget {
  const WindUpCar({super.key, required this.pull, required this.top});
  final PullState pull;
  final double top;

  static const height = 110.0;

  @override
  State<WindUpCar> createState() => _WindUpCarState();
}

class _WindUpCarState extends State<WindUpCar> with SingleTickerProviderStateMixin {
  static ui.Image? _sheet; // every wheel position, drawn once
  late final AnimationController _clock;
  final _paint = ValueNotifier<_Car>(const _Car());
  Duration _last = Duration.zero;
  double _speed = 0;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController.unbounded(vsync: this)..addListener(_drive);
    widget.pull.drop.addListener(_pulled);
    widget.pull.stage.addListener(_changed);
    if (_sheet == null) _loadSheet();
  }

  Future<void> _loadSheet() async {
    final bytes = await rootBundle.load('assets/cars/refresh.webp');
    final frame = await (await ui.instantiateImageCodec(bytes.buffer.asUint8List())).getNextFrame();
    _sheet = frame.image;
    if (mounted) _paint.value = _paint.value.copy();
  }

  PullStage get _stage => widget.pull.stage.value;

  /// Winds the car up with the finger.
  void _pulled() {
    if (_stage != PullStage.pulling && _stage != PullStage.ready) return;
    final x = -.5 * math.max(0.0, widget.pull.drop.value - widget.top);
    _paint.value = _paint.value.copy(x: x, roll: x, speed: 0);
  }

  void _changed() {
    switch (_stage) {
      case PullStage.working:
        _leaving = false;
        if (Motion.calm(context) || _clock.isAnimating) return;
        _last = Duration.zero;
        _speed = 0;
        _clock.repeat(min: 0, max: 1, period: const Duration(seconds: 1));
      case PullStage.done || PullStage.failed:
        _leaving = true;
      case PullStage.idle:
        _clock.stop();
        _leaving = false;
        _paint.value = const _Car();
      default:
        break;
    }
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
    widget.pull.drop.removeListener(_pulled);
    widget.pull.stage.removeListener(_changed);
    _clock.dispose();
    _paint.dispose();
    super.dispose();
  }

  String _text(PullStage s) => switch (s) {
    PullStage.idle || PullStage.pulling || PullStage.ready => 'Refresh',
    PullStage.working || PullStage.done => 'Refreshing',
    PullStage.failed => 'Couldn’t refresh',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final road = Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _CarPainter(_paint))),
        ),
        Positioned(
          left: 20,
          top: 9,
          child: ValueListenableBuilder(
            valueListenable: widget.pull.stage,
            builder: (context, stage, _) => Semantics(
              liveRegion: stage != PullStage.idle,
              child: Swap(
                alignment: Alignment.centerLeft,
                child: Text(
                  _text(stage),
                  key: ValueKey(_text(stage)),
                  style: T.of(15, 700, color: c.ink, height: 1.2),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    return ValueListenableBuilder(
      valueListenable: widget.pull.drop,
      builder: (context, drop, child) => drop <= 0
          ? const SizedBox(width: double.infinity)
          : SizedBox(width: double.infinity, height: drop, child: child),
      child: ClipRect(
        child: ColoredBox(
          color: c.soft,
          child: OverflowBox(
            alignment: Alignment.bottomCenter,
            minHeight: WindUpCar.height,
            maxHeight: WindUpCar.height,
            child: road,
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
