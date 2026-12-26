import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'icons.dart';
import 'tokens.dart';

/// Pull a message to the right to answer it. It follows the finger, resists
/// past the point where it counts, and springs back at the speed it was let go.
class SwipeToReply extends StatefulWidget {
  const SwipeToReply({super.key, required this.onReply, required this.child});
  final VoidCallback onReply;
  final Widget child;

  @override
  State<SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<SwipeToReply> with SingleTickerProviderStateMixin {
  static const _enough = 60.0;
  late final AnimationController _x;
  double _pull = 0;
  bool _counts = false;

  @override
  void initState() {
    super.initState();
    _x = AnimationController.unbounded(vsync: this, value: 0);
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  static double _soft(double d) => d <= _enough ? d : _enough + (d - _enough) * 34 / (34 + (d - _enough) * .55);

  void _move(DragUpdateDetails d) {
    _pull = math.max(0, _pull + d.delta.dx);
    _x.value = _soft(_pull);
    final counts = _pull >= _enough;
    if (counts && !_counts) HapticFeedback.mediumImpact();
    _counts = counts;
  }

  void _end(double speed) {
    if (_counts) widget.onReply();
    _counts = false;
    _pull = 0;
    _x.animateWith(
      SpringSimulation(
        SpringDescription.withDampingRatio(mass: 1, stiffness: 420),
        _x.value,
        0,
        speed.clamp(-2000, 2000),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onHorizontalDragStart: (_) {
      _x.stop();
      _pull = _x.value;
    },
    onHorizontalDragUpdate: _move,
    onHorizontalDragEnd: (d) => _end(d.primaryVelocity ?? 0),
    onHorizontalDragCancel: () => _end(0),
    child: AnimatedBuilder(
      animation: _x,
      child: widget.child,
      builder: (context, child) {
        final x = math.max(0.0, _x.value), k = (x / _enough).clamp(0.0, 1.0);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (x > 1)
              Positioned(
                left: x / 2 - 18,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Opacity(
                    opacity: k,
                    child: Transform.scale(
                      scale: .7 + .3 * k,
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _counts ? context.c.accent : context.c.soft,
                          shape: BoxShape.circle,
                        ),
                        child: RIcon(Ic.reply, size: 17, color: _counts ? context.c.onAccent : context.c.ink),
                      ),
                    ),
                  ),
                ),
              ),
            Transform.translate(offset: Offset(x, 0), child: child),
          ],
        );
      },
    ),
  );
}
