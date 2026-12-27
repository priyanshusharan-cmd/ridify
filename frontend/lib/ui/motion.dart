import 'dart:async';
import 'package:flutter/widgets.dart';

/// The app's motion: three curves and a handful of lengths, used everywhere.
abstract final class Motion {
  /// Things arriving or answering a touch: quick start, soft landing.
  static const out = Cubic(.23, 1, .32, 1);

  /// Things already on screen moving somewhere else.
  static const move = Cubic(.65, 0, .15, 1);

  /// Sheets, like the ones built into the phone.
  static const sheet = Cubic(.32, .72, 0, 1);

  static const press = Duration(milliseconds: 150);
  static const fast = Duration(milliseconds: 220);
  static const base = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 480);

  /// The one long move, from the splash into the app.
  static const opening = Duration(milliseconds: 900);

  /// True when the phone asks for less movement.
  static bool calm(BuildContext context) => MediaQuery.disableAnimationsOf(context);
}

/// Fades and lifts its child into place once. With Reduce Motion it only fades.
class Arrive extends StatefulWidget {
  const Arrive({
    super.key,
    this.delay = Duration.zero,
    this.from = 14,
    this.duration = const Duration(milliseconds: 420),
    required this.child,
  });

  /// A place in a short sequence. Later items wait less and less, so long
  /// lists never keep anyone waiting.
  Arrive.at(
    int index, {
    super.key,
    this.from = 14,
    this.duration = const Duration(milliseconds: 420),
    required this.child,
  }) : delay = Duration(milliseconds: index <= 0 ? 0 : (220 * (1 - 1 / (1 + index * .28))).round());

  final Duration delay;
  final double from;
  final Duration duration;
  final Widget child;

  @override
  State<Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<Arrive> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: widget.duration);
  late final _ease = CurvedAnimation(parent: _run, curve: Motion.out);
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _run.forward();
    } else {
      _wait = Timer(widget.delay, () => mounted ? _run.forward() : null);
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _ease.dispose();
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lift = Motion.calm(context) ? 0.0 : widget.from;
    return FadeTransition(
      opacity: _ease,
      child: AnimatedBuilder(
        animation: _ease,
        builder: (_, child) => Transform.translate(offset: Offset(0, lift * (1 - _ease.value)), child: child),
        child: widget.child,
      ),
    );
  }
}

/// Swaps one child for another in the same spot with a quick crossfade.
class Swap extends StatelessWidget {
  const Swap({super.key, required this.child, this.alignment = Alignment.center, this.duration = Motion.fast});

  final Widget child;
  final Alignment alignment;
  final Duration duration;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duration,
    // One after the other: two words on top of each other can't be read
    switchInCurve: const Interval(.35, 1, curve: Motion.out),
    switchOutCurve: const Interval(.6, 1),
    layoutBuilder: (now, before) => Stack(alignment: alignment, children: [...before, ?now]),
    child: child,
  );
}

/// Swaps two full screens of content: the old one clears first, then the new
/// one arrives, so the two never show through each other.
class Handover extends StatelessWidget {
  const Handover({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 420),
    switchInCurve: const Interval(.34, 1, curve: Motion.out),
    switchOutCurve: const Interval(.62, 1),
    child: child,
  );
}

/// Waits with something heavy, such as a map, until the screen has finished
/// sliding in. The slide stays smooth and nobody notices the wait.
class AfterOpening extends StatefulWidget {
  const AfterOpening({super.key, required this.child, required this.until});
  final Widget child;

  /// Shown in its place, usually a plain colour.
  final Widget until;

  @override
  State<AfterOpening> createState() => _AfterOpeningState();
}

class _AfterOpeningState extends State<AfterOpening> {
  Animation<double>? _route;
  bool _open = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_open || _route != null) return;
    final route = ModalRoute.of(context), a = route?.animation;
    // A new page is laid out once out of sight, and says it is open then
    if (a == null || a.isCompleted && !route!.offstage) {
      _open = true;
    } else {
      _route = a..addStatusListener(_moved);
    }
  }

  void _moved(AnimationStatus s) {
    if (s != AnimationStatus.completed) return;
    _route!.removeStatusListener(_moved);
    if (mounted) setState(() => _open = true);
  }

  @override
  void dispose() {
    _route?.removeStatusListener(_moved);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _open ? widget.child : widget.until;
}
