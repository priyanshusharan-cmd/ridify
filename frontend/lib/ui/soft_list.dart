import 'package:flutter/material.dart';
import 'motion.dart';
import 'tokens.dart';

/// A short list whose rows open when they appear and close when they go, so
/// nothing jumps when news arrives. Every child needs its own key.
///
/// With [gap] the list also puts that much room under each row, and a row that
/// arrives later drops in with a dark outline that fades, so it gets noticed.
class SoftList extends StatefulWidget {
  const SoftList({super.key, required this.children, this.gap});
  final List<Widget> children;
  final double? gap;

  @override
  State<SoftList> createState() => _SoftListState();
}

class _Row {
  _Row(this.child, this.run, [this.glow]);
  Widget child;
  final AnimationController run;

  /// The outline of a row that has just arrived.
  final AnimationController? glow;
  late final size = CurvedAnimation(parent: run, curve: Motion.out, reverseCurve: Curves.easeIn);
  bool leaving = false;

  void dispose() {
    size.dispose();
    run.dispose();
    glow?.dispose();
  }
}

class _SoftListState extends State<SoftList> with TickerProviderStateMixin {
  late List<_Row> _rows = [for (final c in widget.children) _Row(c, _clock(1))];

  AnimationController _clock(double value) =>
      AnimationController(vsync: this, duration: Motion.base, reverseDuration: Motion.fast, value: value);

  @override
  void didUpdateWidget(SoftList old) {
    super.didUpdateWidget(old);
    final calm = Motion.calm(context);
    final had = {for (final r in _rows) r.child.key: r};
    final next = <_Row>[];
    for (final c in widget.children) {
      final r = had.remove(c.key);
      if (r == null) {
        final glow = widget.gap == null
            ? null
            : (AnimationController(vsync: this, duration: const Duration(milliseconds: 2100))..forward());
        next.add(_Row(c, _clock(calm ? 1 : 0), glow)..run.forward());
      } else {
        r.child = c;
        if (r.leaving) {
          r.leaving = false;
          r.run.forward();
        }
        next.add(r);
      }
    }
    // What is gone closes where it was
    for (final r in had.values) {
      next.insert(_rows.indexOf(r).clamp(0, next.length), r);
      if (r.leaving) continue;
      r.leaving = true;
      (calm ? (r.run..value = 0).reverse() : r.run.reverse()).whenComplete(() {
        if (mounted && r.leaving) setState(() => _rows = [..._rows]..remove(r..dispose()));
      });
    }
    _rows = next;
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final r in _rows)
        IgnorePointer(
          key: r.child.key,
          ignoring: r.leaving,
          child: SizeTransition(
            sizeFactor: r.size,
            alignment: Alignment.topCenter,
            child: FadeTransition(
              opacity: r.run,
              child: widget.gap == null
                  ? r.child
                  : Padding(
                      padding: EdgeInsets.only(bottom: widget.gap!),
                      child: r.glow == null ? r.child : _Arriving(run: r.size, glow: r.glow!, child: r.child),
                    ),
            ),
          ),
        ),
    ],
  );
}

class _Arriving extends StatelessWidget {
  const _Arriving({required this.run, required this.glow, required this.child});
  final Animation<double> run, glow;
  final Widget child;

  static final _drop = Tween(begin: const Offset(0, -.08), end: Offset.zero);
  static final _grow = Tween(begin: .97, end: 1.0);
  static final _fade = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.ease)), weight: 70),
  ]);

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: _drop.animate(run),
    child: ScaleTransition(
      scale: _grow.animate(run),
      child: Stack(
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: FadeTransition(
                opacity: _fade.animate(glow),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: context.c.ink, width: 3),
                    borderRadius: BorderRadius.circular(Corner.card),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
