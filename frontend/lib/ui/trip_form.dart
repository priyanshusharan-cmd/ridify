import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import '../core/place.dart';
import '../core/ride_view.dart';
import 'controls.dart';
import 'icons.dart';
import 'motion.dart';
import 'pieces.dart';
import 'press.dart';
import 'tokens.dart';

/// From and to, with a button to swap them. Used to find and to offer.
class RouteCard extends StatelessWidget {
  const RouteCard({
    super.key,
    required this.from,
    required this.to,
    required this.onFrom,
    required this.onTo,
    required this.onFromMap,
    required this.onToMap,
    required this.onSwap,
    this.locating = false,
    this.rowHeight = 67,
  });
  final Place? from, to;
  final VoidCallback onFrom, onTo, onFromMap, onToMap, onSwap;

  /// Still finding out where the person is.
  final bool locating;
  final double rowHeight;

  @override
  Widget build(BuildContext context) => RCard(
    padding: EdgeInsets.zero,
    child: Stack(
      alignment: Alignment.centerRight,
      children: [
        Column(
          children: [
            _PlaceRow(
              from,
              start: true,
              empty: locating ? 'Finding you' : 'Where from?',
              busy: locating,
              height: rowHeight,
              onTap: onFrom,
              onMap: onFromMap,
            ),
            const Padding(padding: EdgeInsets.only(left: 48, right: 16), child: Line()),
            _PlaceRow(to, start: false, empty: 'Where to?', height: rowHeight, onTap: onTo, onMap: onToMap),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 56),
          child: _SwapButton(onTap: onSwap),
        ),
      ],
    ),
  );
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow(
    this.place, {
    required this.start,
    required this.empty,
    required this.onTap,
    required this.onMap,
    required this.height,
    this.busy = false,
  });
  final Place? place;
  final bool start, busy;
  final double height;
  final String empty;
  final VoidCallback onTap, onMap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, p = place;
    return Row(
      children: [
        Expanded(
          child: Pressable(
            onTap: onTap,
            scale: .99,
            label: p == null ? empty : '${start ? 'From' : 'To'} ${p.name}, change',
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  CustomPaint(size: const Size.square(14), painter: _EndPainter(start, c.ink)),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Swap(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        key: ValueKey(p?.address ?? empty),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (p == null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    empty,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: T.of(18, busy ? 450 : 650, color: busy ? c.sub : c.ink),
                                  ),
                                ),
                                if (busy) ...[const SizedBox(width: 8), const Dots(size: 5)],
                              ],
                            )
                          else ...[
                            Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: T.of(18, 700, color: c.ink, height: 1.25),
                            ),
                            if (p.detail.isNotEmpty)
                              Text(
                                p.detail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: T.small.copyWith(color: c.sub),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 58),
                ],
              ),
            ),
          ),
        ),
        Pressable(
          onTap: onMap,
          label: start ? 'Choose the pickup on the map' : 'Choose the drop on the map',
          child: SizedBox(
            width: 52,
            height: 60,
            child: Center(child: RIcon(Ic.map, size: 21, color: c.sub)),
          ),
        ),
      ],
    );
  }
}

class _EndPainter extends CustomPainter {
  _EndPainter(this.start, this.ink);
  final bool start;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero);
    if (start) {
      canvas.drawCircle(
        o,
        5,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 13, height: 13), const Radius.circular(4)),
        Paint()..color = ink,
      );
    }
  }

  @override
  bool shouldRepaint(_EndPainter old) => old.start != start || old.ink != ink;
}

class _SwapButton extends StatefulWidget {
  const _SwapButton({required this.onTap});
  final VoidCallback onTap;
  @override
  State<_SwapButton> createState() => _SwapButtonState();
}

class _SwapButtonState extends State<_SwapButton> {
  int _turns = 0;

  @override
  Widget build(BuildContext context) => Pressable(
    label: 'Swap from and to',
    scale: .9,
    radius: 23,
    onTap: () {
      HapticFeedback.selectionClick();
      setState(() => _turns++);
      widget.onTap();
    },
    child: Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.c.accent,
        shape: BoxShape.circle,
        border: Border.all(color: context.c.bg, width: 2),
      ),
      child: AnimatedRotation(
        turns: Motion.calm(context) ? 0 : _turns / 2,
        duration: Motion.base,
        curve: Motion.out,
        child: RIcon(Ic.swap, size: 20, color: context.c.onAccent, weight: 2.2),
      ),
    ),
  );
}

/// The day and time of a trip. Null means right now.
class WhenRow extends StatelessWidget {
  const WhenRow({super.key, required this.leave, required this.onDate, required this.onTime});
  final DateTime? leave;
  final VoidCallback onDate, onTime;

  @override
  Widget build(BuildContext context) {
    final l = leave;
    return Row(
      children: [
        Expanded(
          child: _Box(icon: Ic.cal, label: 'Date', value: l == null ? 'Today' : dayLabel(l), onTap: onDate),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Box(icon: Ic.clock, label: 'Time', value: l == null ? 'Now' : clockLabel(l), onTap: onTime),
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.icon, required this.label, required this.value, required this.onTap});
  final Ic icon;
  final String label, value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => RCard(
    onTap: onTap,
    label: '$label $value, change',
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      children: [
        RIcon(icon, size: 21, color: context.c.sub),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: T.small.copyWith(color: context.c.sub)),
              Swap(
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  key: ValueKey(value),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.of(17, 700, color: context.c.ink, height: 1.25),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
