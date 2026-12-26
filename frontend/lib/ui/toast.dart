import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/error_text.dart';
import 'icons.dart';
import 'motion.dart';
import 'tokens.dart';

/// Short messages that drop in from the top, over any screen.
abstract final class Toast {
  static final _now = ValueNotifier<_Message?>(null);

  static void say(BuildContext context, String text) => _show(text, null);
  static void good(BuildContext context, String text) => _show(text, true);
  static void bad(BuildContext context, String text) => _show(text, false);

  static void _show(String text, bool? good) => _now.value = _Message(cleanErrorText(text), good);
}

class _Message {
  const _Message(this.text, this.good);
  final String text;
  final bool? good;
}

/// Sits above the whole app and shows what [Toast] is told.
class ToastHost extends StatefulWidget {
  const ToastHost({super.key, required this.child});
  final Widget child;

  @override
  State<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<ToastHost> with SingleTickerProviderStateMixin {
  late final AnimationController _run;
  _Message? _message;
  Timer? _away;
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 380), reverseDuration: Motion.fast);
    Toast._now.addListener(_told);
  }

  void _told() {
    final m = Toast._now.value;
    if (m == null) return;
    setState(() {
      _message = m;
      _drag = 0;
    });
    _run.forward();
    _away?.cancel();
    // Bad news takes longer to read
    _away = Timer(Duration(milliseconds: m.good == false ? 4600 : 3200), _hide);
  }

  void _hide() {
    _away?.cancel();
    if (mounted) _run.reverse();
  }

  @override
  void dispose() {
    Toast._now.removeListener(_told);
    _away?.cancel();
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _message, calm = Motion.calm(context);
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        if (m != null)
          Positioned(
            left: 14,
            right: 14,
            top: MediaQuery.paddingOf(context).top + 6,
            child: AnimatedBuilder(
              animation: _run,
              builder: (context, child) {
                if (_run.value == 0) return const SizedBox.shrink();
                final t = (_run.status == AnimationStatus.reverse ? Curves.easeIn : Motion.sheet).transform(_run.value);
                return Opacity(
                  opacity: Curves.easeOut.transform((_run.value * 2).clamp(0, 1)),
                  child: Transform.translate(offset: Offset(0, calm ? 0 : -92 * (1 - t) + _drag), child: child),
                );
              },
              child: GestureDetector(
                onTap: _hide,
                onVerticalDragUpdate: (d) =>
                    setState(() => _drag = (_drag + (_drag > 0 ? d.delta.dy * .3 : d.delta.dy)).clamp(-120, 14)),
                onVerticalDragEnd: (d) =>
                    _drag < -14 || (d.primaryVelocity ?? 0) < -200 ? _hide() : setState(() => _drag = 0),
                child: Center(
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 13, 18, 13),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [BoxShadow(color: Color(0x3D000000), blurRadius: 24, offset: Offset(0, 8))],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (m.good != null) ...[
                            RIcon(
                              m.good! ? Ic.check : Ic.warn,
                              size: 19,
                              color: m.good! ? const Color(0xFF7BE0AE) : const Color(0xFFFF9A8D),
                              weight: 2.6,
                            ),
                            const SizedBox(width: 10),
                          ],
                          Flexible(
                            child: Semantics(
                              liveRegion: true,
                              child: Text(m.text, style: T.of(16, 650, color: Colors.white, height: 1.3)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
