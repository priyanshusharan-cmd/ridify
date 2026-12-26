import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import '../core/constants.dart';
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
  });
  final Place? from, to;
  final VoidCallback onFrom, onTo, onFromMap, onToMap, onSwap;

  /// Still finding out where the person is.
  final bool locating;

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
              empty: locating ? 'Finding where you are' : 'Where from?',
              busy: locating,
              onTap: onFrom,
              onMap: onFromMap,
            ),
            const Padding(padding: EdgeInsets.only(left: 48, right: 16), child: Line()),
            _PlaceRow(to, start: false, empty: 'Where to?', onTap: onTo, onMap: onToMap),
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
    this.busy = false,
  });
  final Place? place;
  final bool start, busy;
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
              constraints: const BoxConstraints(minHeight: 66),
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
  const WhenRow({super.key, required this.leave, required this.onTap});
  final DateTime? leave;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = leave;
    return Row(
      children: [
        Expanded(
          child: _Box(icon: Ic.cal, label: 'Date', value: l == null ? 'Today' : dayLabel(l), onTap: onTap),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Box(icon: Ic.clock, label: 'Time', value: l == null ? 'Now' : clockLabel(l), onTap: onTap),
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

/// What was picked in the "when" sheet. [at] is null for right now.
class Leaving {
  const Leaving(this.at);
  final DateTime? at;
}

/// One sheet for the day and the time. Null when it was closed.
Future<Leaving?> askWhen(BuildContext context, DateTime? now) =>
    showSheet<Leaving>(context, builder: (_) => _WhenSheet(now));

class _WhenSheet extends StatefulWidget {
  const _WhenSheet(this.start);
  final DateTime? start;
  @override
  State<_WhenSheet> createState() => _WhenSheetState();
}

class _WhenSheetState extends State<_WhenSheet> {
  static const _step = 5; // minutes

  /// The next five-minute mark that is still ahead.
  static DateTime _soon() {
    final n = DateTime.now().add(const Duration(minutes: 10));
    return DateTime(n.year, n.month, n.day, n.hour, n.minute - n.minute % _step + _step);
  }

  late DateTime? _at = widget.start == null || widget.start!.isBefore(DateTime.now()) ? null : widget.start;

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  void _pickDay(DateTime? day) {
    if (day == null) return setState(() => _at = null);
    final time = _at ?? _soon();
    var next = DateTime(day.year, day.month, day.day, time.hour, time.minute - time.minute % _step);
    if (next.isBefore(DateTime.now())) next = _soon();
    setState(() => _at = next);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, soon = _soon(), first = _day(soon);
    final last = _day(DateTime.now()).add(const Duration(days: kMaxDaysAhead));
    final at = _at;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('When are you leaving?', style: T.heading.copyWith(color: c.ink)),
        const SizedBox(height: 18),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              Chips<DateTime?>(
                options: {
                  null: 'Now',
                  for (var d = first; !d.isAfter(last); d = DateTime(d.year, d.month, d.day + 1)) d: dayLabel(d),
                },
                value: at == null ? null : _day(at),
                onChanged: _pickDay,
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: Motion.base,
          curve: Motion.out,
          alignment: Alignment.topCenter,
          child: at == null
              ? const SizedBox(width: double.infinity, height: 20)
              : SizedBox(
                  height: 204,
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: Brightness.light,
                      textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: T.of(23, 600, color: c.ink)),
                    ),
                    child: CupertinoDatePicker(
                      key: ValueKey(_day(at)),
                      mode: CupertinoDatePickerMode.time,
                      minuteInterval: _step,
                      initialDateTime: at,
                      minimumDate: _day(at) == _day(soon) ? soon.subtract(const Duration(minutes: _step)) : null,
                      onDateTimeChanged: (t) =>
                          setState(() => _at = DateTime(at.year, at.month, at.day, t.hour, t.minute)),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 6),
        RButton(
          at == null
              ? 'Leave now'
              : 'Leave ${dayLabel(at).toLowerCase().startsWith('to') ? dayLabel(at).toLowerCase() : dayLabel(at)} at ${clockLabel(at)}',
          onTap: () => Navigator.pop(context, Leaving(_at)),
        ),
      ],
    );
  }
}
