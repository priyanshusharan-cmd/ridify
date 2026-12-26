import 'package:flutter/material.dart';
import 'motion.dart';

/// A short list whose rows open when they appear and close when they go, so
/// nothing jumps when news arrives. Every child needs its own key.
class SoftList extends StatefulWidget {
  const SoftList({super.key, required this.children});
  final List<Widget> children;

  @override
  State<SoftList> createState() => _SoftListState();
}

class _Row {
  _Row(this.child, this.run);
  Widget child;
  final AnimationController run;
  late final size = CurvedAnimation(parent: run, curve: Motion.out, reverseCurve: Curves.easeIn);
  bool leaving = false;

  void dispose() {
    size.dispose();
    run.dispose();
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
        next.add(_Row(c, _clock(calm ? 1 : 0))..run.forward());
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
            child: FadeTransition(opacity: r.run, child: r.child),
          ),
        ),
    ],
  );
}
