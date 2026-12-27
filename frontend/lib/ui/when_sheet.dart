import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants.dart';
import '../core/ride_view.dart';
import 'controls.dart';
import 'motion.dart';
import 'pieces.dart';
import 'press.dart';
import 'tokens.dart';

/// What was chosen. A null time means right now.
class Leaving {
  const Leaving(this.at);
  final DateTime? at;
}

/// Asks for the day and the time, with a calendar and a clock. [clock] says
/// which of the two opens first. Null when it was closed.
Future<Leaving?> askWhen(BuildContext context, DateTime? now, {bool clock = true}) =>
    showSheet<Leaving>(context, builder: (_) => WhenSheet(now, clock: clock));

class WhenSheet extends StatefulWidget {
  const WhenSheet(this.start, {super.key, this.clock = true});
  final DateTime? start;
  final bool clock;
  @override
  State<WhenSheet> createState() => _WhenSheetState();
}

class _WhenSheetState extends State<WhenSheet> {
  static const _step = 5; // minutes

  /// The next five-minute mark that leaves a little time.
  static DateTime _soon() {
    final n = DateTime.now().add(const Duration(minutes: 10));
    return DateTime(n.year, n.month, n.day, n.hour, n.minute - n.minute % _step + _step);
  }

  late DateTime _at = widget.start == null || widget.start!.isBefore(DateTime.now()) ? _soon() : widget.start!;
  late bool _clock = widget.clock;

  void _pickDay(DateTime day) {
    HapticFeedback.selectionClick();
    var next = DateTime(day.year, day.month, day.day, _at.hour, _at.minute);
    if (!next.isAfter(DateTime.now())) next = _soon();
    setState(() {
      _at = next;
      _clock = true; // the time comes next
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, late = !_at.isAfter(DateTime.now()), day = dayLabel(_at);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('When?', style: T.heading.copyWith(color: c.ink)),
            ),
            Pressable(
              onTap: () => Navigator.pop(context, const Leaving(null)),
              child: SizedBox(
                height: 44,
                child: Center(
                  child: Text(
                    'Leave now',
                    style: T.of(16, 700, color: c.ink).copyWith(decoration: TextDecoration.underline),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Choice<bool>(
          options: {false: day, true: clockLabel(_at)},
          value: _clock,
          onChanged: (v) => setState(() => _clock = v),
        ),
        const SizedBox(height: 18),
        AnimatedSize(
          duration: Motion.base,
          curve: Motion.sheet,
          alignment: Alignment.topCenter,
          child: Handover(
            child: _clock
                ? ClockFace(
                    key: const ValueKey('clock'),
                    hour: _at.hour,
                    minute: _at.minute,
                    step: _step,
                    onChanged: (h, m) => setState(() => _at = DateTime(_at.year, _at.month, _at.day, h, m)),
                  )
                : _Calendar(key: const ValueKey('calendar'), day: _at, onPick: _pickDay),
          ),
        ),
        const SizedBox(height: 20),
        RButton(
          late
              ? 'That time has passed'
              : 'Leave ${day.startsWith('To') ? day.toLowerCase() : day} at ${clockLabel(_at)}',
          onTap: late ? null : () => Navigator.pop(context, Leaving(_at)),
        ),
      ],
    );
  }
}

/// The weeks a ride can be planned in.
class _Calendar extends StatelessWidget {
  const _Calendar({super.key, required this.day, required this.onPick});
  final DateTime day;
  final ValueChanged<DateTime> onPick;

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.c, n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final last = DateTime(n.year, n.month, n.day + kMaxDaysAhead);
    final monday = DateTime(n.year, n.month, n.day - today.weekday + 1);
    final weeks = (last.difference(monday).inHours / 24).round() ~/ 7 + 1;
    final title = today.month == last.month
        ? '${_months[today.month - 1]} ${today.year}'
        : '${_months[today.month - 1]} and ${_months[last.month - 1]}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(title, style: T.strong.copyWith(color: c.ink)),
        ),
        Row(
          children: [
            for (final d in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
              Expanded(
                child: Text(
                  d,
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: T.small.copyWith(color: c.sub),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var w = 0; w < weeks; w++)
          Row(
            children: [
              for (var d = 0; d < 7; d++)
                Expanded(child: _day(context, DateTime(monday.year, monday.month, monday.day + w * 7 + d), today, last)),
            ],
          ),
      ],
    );
  }

  Widget _day(BuildContext context, DateTime d, DateTime today, DateTime last) {
    final c = context.c, open = !d.isBefore(today) && !d.isAfter(last);
    final on = d.year == day.year && d.month == day.month && d.day == day.day;
    return Pressable(
      onTap: open ? () => onPick(d) : null,
      selected: on,
      label: dayLabel(d),
      radius: 23,
      scale: .9,
      child: SizedBox(
        height: 52,
        child: Center(
          child: AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.out,
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? c.accent : c.bg,
              border: Border.all(color: on ? c.accent : (d == today ? c.lineStrong : c.bg), width: 1.5),
            ),
            child: Text(
              '${d.day}',
              textScaler: TextScaler.noScaling,
              style: T.of(17, on ? 750 : 600, color: on ? c.onAccent : (open ? c.ink : c.lineStrong), figures: true),
            ),
          ),
        ),
      ),
    );
  }
}

/// A clock whose hand is turned with a finger: first the hour, then the
/// minutes.
class ClockFace extends StatefulWidget {
  const ClockFace({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
    this.step = 5,
  });
  final int hour, minute, step;
  final void Function(int hour, int minute) onChanged;

  @override
  State<ClockFace> createState() => _ClockFaceState();
}

class _ClockFaceState extends State<ClockFace> with TickerProviderStateMixin {
  bool _minutes = false;

  /// Where the hand points, in turns from the top. Follows the finger freely
  /// and settles on a mark when it is let go.
  late final _hand = ValueNotifier<double>(_mark);
  late final AnimationController _settle, _face;
  double _from = 0, _to = 0;
  bool _held = false;

  bool get _pm => widget.hour >= 12;
  double get _mark => _minutes ? widget.minute / 60 : widget.hour % 12 / 12;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 280))
      ..addListener(() => _hand.value = _from + (_to - _from) * Motion.out.transform(_settle.value));
    _face = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  }

  @override
  void didUpdateWidget(ClockFace old) {
    super.didUpdateWidget(old);
    if (!_held) _rest();
  }

  @override
  void dispose() {
    _settle.dispose();
    _face.dispose();
    _hand.dispose();
    super.dispose();
  }

  /// Turns the hand to its mark, the short way round.
  void _rest() {
    var gap = (_mark - _hand.value) % 1;
    if (gap > .5) gap -= 1;
    if (gap.abs() < .0005) return;
    _from = _hand.value;
    _to = _from + gap;
    if (Motion.calm(context)) {
      _hand.value = _to;
    } else {
      _settle.forward(from: 0);
    }
  }

  void _show({required bool minutes}) {
    if (_minutes == minutes) return;
    setState(() => _minutes = minutes);
    minutes ? _face.forward() : _face.reverse();
    _rest();
  }

  void _point(Offset at, double side) {
    final d = at - Offset(side / 2, side / 2);
    if (d.distance < 12) return; // too close to the middle to mean anything
    _settle.stop();
    final turn = (math.atan2(d.dx, -d.dy) / (2 * math.pi)) % 1;
    _hand.value = turn;
    var h = widget.hour, m = widget.minute;
    if (_minutes) {
      m = (turn * 60 / widget.step).round() * widget.step % 60;
    } else {
      h = (turn * 12).round() % 12 + (_pm ? 12 : 0);
    }
    if (h == widget.hour && m == widget.minute) return;
    HapticFeedback.selectionClick();
    widget.onChanged(h, m);
  }

  void _letGo() {
    _held = false;
    _rest();
    if (!_minutes) {
      // The hour is set, so the minutes come next
      Future<void>.delayed(const Duration(milliseconds: 260), () {
        if (mounted && !_held) _show(minutes: true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, h = widget.hour % 12 == 0 ? 12 : widget.hour % 12;
    Widget part(String text, {required bool minutes, required String label}) => Pressable(
      onTap: () => _show(minutes: minutes),
      selected: _minutes == minutes,
      label: label,
      radius: Corner.control,
      scale: .96,
      child: AnimatedContainer(
        duration: Motion.fast,
        width: 78,
        height: 62,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _minutes == minutes ? c.soft : c.bg,
          borderRadius: BorderRadius.circular(Corner.control),
        ),
        child: Text(
          text,
          textScaler: TextScaler.noScaling,
          style: T.figure(42, color: _minutes == minutes ? c.ink : c.sub),
        ),
      ),
    );

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            part('$h', minutes: false, label: 'Hour $h'),
            Text(':', textScaler: TextScaler.noScaling, style: T.figure(38, color: c.ink)),
            part(
              widget.minute.toString().padLeft(2, '0'),
              minutes: true,
              label: 'Minute ${widget.minute}',
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 116,
              child: Choice<bool>(
                height: 48,
                options: const {false: 'AM', true: 'PM'},
                value: _pm,
                onChanged: (pm) => widget.onChanged(widget.hour % 12 + (pm ? 12 : 0), widget.minute),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Semantics(
          label: _minutes ? 'Minutes' : 'Hours',
          value: _minutes ? '${widget.minute}' : '$h',
          slider: true,
          onIncrease: () => _nudge(1),
          onDecrease: () => _nudge(-1),
          increasedValue: _after(1),
          decreasedValue: _after(-1),
          child: LayoutBuilder(
            builder: (context, box) {
              final side = math.min(box.maxWidth, 244.0);
              return RawGestureDetector(
                gestures: {
                  _Grab: GestureRecognizerFactoryWithHandlers<_Grab>(
                    _Grab.new,
                    (g) => g
                      ..onDown = (d) {
                        _held = true;
                        _point(d.localPosition, side);
                      }
                      ..onUpdate = (d) {
                        _point(d.localPosition, side);
                      }
                      ..onEnd = (_) {
                        _letGo();
                      }
                      ..onCancel = _letGo,
                  ),
                },
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size.square(side),
                    painter: _FacePainter(hand: _hand, face: _face, ink: c.ink, soft: c.soft, on: c.onAccent),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// What one step more or less would be, for a screen reader.
  String _after(int by) {
    if (_minutes) return '${(widget.minute + by * widget.step) % 60}';
    final h = (widget.hour + by) % 12;
    return '${h == 0 ? 12 : h}';
  }

  void _nudge(int by) {
    if (_minutes) {
      widget.onChanged(widget.hour, (widget.minute + by * widget.step) % 60);
    } else {
      widget.onChanged((widget.hour % 12 + by) % 12 + (_pm ? 12 : 0), widget.minute);
    }
  }
}

/// Takes the touch at once, so turning the hand never drags the sheet.
class _Grab extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter({required this.hand, required this.face, required this.ink, required this.soft, required this.on})
    : super(repaint: Listenable.merge([hand, face]));
  final ValueNotifier<double> hand;

  /// 0 shows the hours, 1 the minutes.
  final Animation<double> face;
  final Color ink, soft, on;

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero), r = size.width / 2, ring = r - 29;
    canvas.drawCircle(o, r, Paint()..color = soft);
    _numbers(canvas, o, ring, ink);
    final a = hand.value * 2 * math.pi, knob = o + Offset(math.sin(a), -math.cos(a)) * ring;
    final dark = Paint()
      ..color = ink
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(o, knob, dark);
    canvas.drawCircle(o, 5, dark);
    canvas.drawCircle(knob, 23, dark);
    // Whatever number lies under the knob turns white, exactly along its edge
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: knob, radius: 23)));
    _numbers(canvas, o, ring, on);
    canvas.restore();
  }

  void _numbers(Canvas canvas, Offset o, double ring, Color color) {
    final t = face.value;
    for (final minutes in [false, true]) {
      final seen = ((minutes ? t : 1 - t) * 2 - 1).clamp(0.0, 1.0);
      if (seen == 0) continue;
      for (var i = 0; i < 12; i++) {
        final text = minutes ? (i * 5).toString().padLeft(2, '0') : '${i == 0 ? 12 : i}';
        final p = TextPainter(
          text: TextSpan(
            text: text,
            style: T.of(17, 650, color: color.withValues(alpha: seen), figures: true),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final a = i / 6 * math.pi;
        p.paint(canvas, o + Offset(math.sin(a), -math.cos(a)) * ring - Offset(p.width / 2, p.height / 2));
        p.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.ink != ink || old.soft != soft;
}
