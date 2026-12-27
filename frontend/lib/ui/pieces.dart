import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/ride_view.dart';
import '../core/utils.dart';
import 'controls.dart';
import 'icons.dart';
import 'motion.dart';
import 'press.dart';
import 'tokens.dart';

/// A white card with a thin line around it.
class RCard extends StatelessWidget {
  const RCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.fill,
    this.border = true,
    this.label,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? fill;
  final bool border;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: fill ?? c.bg,
        borderRadius: BorderRadius.circular(Corner.card),
        border: border ? Border.all(color: c.line, width: 1.5) : null,
      ),
      child: child,
    );
    return onTap == null ? card : Pressable(onTap: onTap, radius: Corner.card, scale: .985, label: label, child: card);
  }
}

/// Rows in one card, split by thin lines.
class RList extends StatelessWidget {
  const RList({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
  });
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => RCard(
    padding: padding,
    child: Column(
      children: [
        for (final (i, w) in children.indexed) ...[if (i > 0) const Line(), w],
      ],
    ),
  );
}

class Line extends StatelessWidget {
  const Line({super.key, this.color});
  final Color? color;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    width: double.infinity,
    child: ColoredBox(color: color ?? context.c.line),
  );
}

/// A person's first letter in a circle. The shade is always the same for the
/// same person.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 44, this.ring, this.onDark = false});
  final String name;

  /// On a black card a black circle would disappear.
  final bool onDark;
  final double size;
  final Color? ring;

  static const _shades = [
    (Color(0xFF000000), Color(0xFFFFFFFF)),
    (Color(0xFFD9D9D9), Color(0xFF000000)),
    (Color(0xFF5E5E5E), Color(0xFFFFFFFF)),
    (Color(0xFFEDEDED), Color(0xFF000000)),
    (Color(0xFF2F2F2F), Color(0xFFFFFFFF)),
  ];

  @override
  Widget build(BuildContext context) {
    var (fill, ink) =
        _shades[name.toLowerCase().trim().codeUnits.fold(0, (a, b) => (a * 31 + b) & 0xFFFF) % _shades.length];
    if (onDark && fill.computeLuminance() < .05) (fill, ink) = (const Color(0xFF8A8A8A), const Color(0xFF000000));
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          border: ring == null ? null : Border.all(color: ring!, width: 2),
        ),
        child: Text(
          initialOf(name),
          textScaler: TextScaler.noScaling,
          style: T.of(size * .42, 750, color: ink, height: 1),
        ),
      ),
    );
  }
}

/// A name, with a green tick when the person's ID has been checked.
class NameTag extends StatelessWidget {
  const NameTag(this.name, {super.key, this.verified = false, this.size = 17, this.color, this.weight = 700});
  final String name;
  final bool verified;
  final double size;
  final double weight;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: T.of(size, weight, color: color ?? context.c.ink, height: 1.25),
        ),
      ),
      if (verified) ...[const SizedBox(width: 5), Tick(size: size - 1)],
    ],
  );
}

/// The green "verified" tick.
class Tick extends StatelessWidget {
  const Tick({super.key, this.size = 16});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Verified',
    child: CustomPaint(size: Size.square(size), painter: _TickPainter(context.c.go)),
  );
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final p = Path();
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? 11.2 : 9.0, a = math.pi * i / 8;
      final o = Offset(12 + r * math.cos(a), 12 + r * math.sin(a));
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p.close();
    canvas.drawPath(p, Paint()..color = color);
    canvas.drawPath(
      Path()
        ..moveTo(7.8, 12.3)
        ..lineTo(10.8, 15.2)
        ..lineTo(16.3, 9.3),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.color != color;
}

/// A person in a row: avatar, name, one line about them, and something after.
class PersonRow extends StatelessWidget {
  const PersonRow({
    super.key,
    required this.name,
    this.detail,
    this.verified = false,
    this.trailing,
    this.onTap,
    this.avatar = 46,
    this.height = 70,
    this.detailInk,
  });
  final String name;
  final String? detail;
  final Color? detailInk;
  final bool verified;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double avatar;
  final double height;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Row(
        children: [
          Avatar(name, size: avatar),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NameTag(name, verified: verified, size: 18),
                if (detail != null && detail!.isNotEmpty)
                  Text(
                    detail!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: T.note.copyWith(color: detailInk ?? context.c.sub),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
    return onTap == null ? row : Pressable(onTap: onTap, scale: .985, child: row);
  }
}

/// "Connaught Place → Cyber City", each end cut short rather than one of them lost.
class FromTo extends StatelessWidget {
  const FromTo(this.from, this.to, {super.key, this.size = 17, this.faint = false});
  final String from, to;
  final double size;
  final bool faint;

  @override
  Widget build(BuildContext context) {
    final c = context.c, style = T.of(size, 700, color: faint ? c.sub : c.ink, height: 1.25);
    return Semantics(
      label: '$from to $to',
      excludeSemantics: true,
      child: Row(
        children: [
          // Room goes by length, so a short name never costs a long one its letters
          Flexible(
            flex: from.length + 1,
            child: Text(from, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * .5),
            child: RIcon(Ic.fwd, size: size - 2, color: c.sub, weight: 2.3),
          ),
          Flexible(
            flex: to.length + 1,
            child: Text(to, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          ),
        ],
      ),
    );
  }
}

enum Tone { plain, dark, good, bad }

/// A short status in a rounded tag.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = Tone.plain, this.icon});
  final String text;
  final Tone tone;
  final Ic? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (fill, ink) = switch (tone) {
      Tone.plain => (c.soft, c.ink),
      Tone.dark => (c.accent, c.onAccent),
      Tone.good => (c.goSoft, c.go),
      Tone.bad => (c.badSoft, c.bad),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[RIcon(icon!, size: 15, color: ink, weight: 2.2), const SizedBox(width: 5)],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.of(14, 700, color: ink, height: 1.15),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pickup above, destination below, joined by a line.
class TripLine extends StatelessWidget {
  const TripLine({
    super.key,
    required this.from,
    required this.to,
    this.fromNote,
    this.toNote,
    this.size = 17,
    this.gap = 14,
  });
  final String from, to;
  final String? fromNote, toNote;
  final double size, gap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget place(String a, String? b) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          a,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: T.of(size, 650, color: c.ink, height: 1.25),
        ),
        if (b != null && b.isNotEmpty)
          Text(
            b,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: T.small.copyWith(color: c.sub),
          ),
      ],
    );
    return Semantics(
      label: 'From $from to $to',
      child: CustomPaint(
        painter: _TripPainter(
          ink: c.ink,
          line: c.lineStrong,
          top: size * 1.25 / 2,
          bottom: (toNote == null || toNote!.isEmpty ? 0 : 14 * 1.3) + size * 1.25 / 2,
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 27),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              place(from, fromNote),
              SizedBox(height: gap),
              place(to, toNote),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripPainter extends CustomPainter {
  _TripPainter({required this.ink, required this.line, required this.top, required this.bottom});
  final Color ink, line;
  final double top, bottom;

  @override
  void paint(Canvas canvas, Size size) {
    final a = Offset(7, top), b = Offset(7, size.height - bottom);
    canvas.drawLine(
      a + const Offset(0, 8),
      b - const Offset(0, 8),
      Paint()
        ..color = line
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      a,
      5,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: b, width: 13, height: 13), const Radius.circular(4)),
      Paint()..color = ink,
    );
  }

  @override
  bool shouldRepaint(_TripPainter old) => old.top != top || old.bottom != bottom || old.ink != ink;
}

/// "4:00 PM", big, with the day behind it if that isn't today. With [today]
/// the day is always said.
class BigTime extends StatelessWidget {
  const BigTime(this.at, {super.key, this.today = false});
  final DateTime? at;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final c = context.c, t = at, clock = t == null ? const ['Now', ''] : clockLabel(t).split(' ');
    final label = t == null ? 'Today' : dayLabel(t);
    final day = label == 'Today' && !today ? '' : (label.startsWith('To') || label == 'Yesterday' ? label.toLowerCase() : label);
    return Text.rich(
      TextSpan(
        text: clock[0],
        style: T.figure(30, color: c.ink),
        children: [
          TextSpan(
            text: ' ${[clock[1], day].where((x) => x.isNotEmpty).join(' ')}',
            style: T.of(16, 650, color: c.sub),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Little seats, filled when taken.
class Seats extends StatelessWidget {
  const Seats({super.key, required this.filled, required this.total, this.size = 16});
  final int filled, total;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$filled of $total seats',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: const EdgeInsets.only(right: 5),
            child: AnimatedContainer(
              duration: Motion.fast,
              curve: Motion.out,
              width: size,
              height: size * 1.12,
              decoration: BoxDecoration(
                color: i < filled ? context.c.ink : context.c.bg,
                border: Border.all(color: i < filled ? context.c.ink : context.c.sub, width: 2),
                borderRadius: BorderRadius.circular(size * .34),
              ),
            ),
          ),
      ],
    ),
  );
}

/// The bar at the top of an inner screen.
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.title,
    this.sub,
    this.subLines = 1,
    this.trailing,
    this.onBack,
    this.back = true,
    this.closing = false,
  });
  final String title;
  final String? sub;
  final int subLines;
  final Widget? trailing;
  final VoidCallback? onBack;
  final bool back;
  final bool closing;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(kGutter, MediaQuery.paddingOf(context).top + 8, kGutter, 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Row(
          children: [
            if (back) ...[
              RoundButton(
                closing ? Ic.close : Ic.back,
                label: closing ? 'Close' : 'Back',
                onTap: onBack ?? () => Navigator.maybePop(context),
              ),
              const SizedBox(width: 13),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.of(20, 700, color: c.ink, height: 1.25),
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub!,
                      maxLines: subLines,
                      overflow: TextOverflow.ellipsis,
                      style: T.small.copyWith(color: c.sub),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ],
        ),
      ),
    );
  }
}

/// The large title on a tab.
class BigTitle extends StatelessWidget {
  const BigTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, kGutter, 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: T.of(36, 750, color: context.c.ink, height: 1.06, track: -.03)),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(text, style: T.section.copyWith(color: context.c.ink)),
        ),
      ),
      ?trailing,
    ],
  );
}

/// The place for a screen's main button, held above the home bar and keyboard.
class Foot extends StatelessWidget {
  const Foot({super.key, required this.child, this.top = 8});
  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ColoredBox(
          color: c.bg,
          child: Padding(
            padding: EdgeInsets.fromLTRB(kGutter, top, kGutter, math.max(MediaQuery.paddingOf(context).bottom, 16) + 4),
            child: child,
          ),
        ),
        // What scrolls under it fades out, so a cut-off list reads as "more below"
        Positioned(
          left: 0,
          right: 0,
          top: -20,
          height: 20,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.bg.withValues(alpha: 0), c.bg],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Nothing here yet, or something went wrong: say what, and what to do next.
class Blank extends StatelessWidget {
  const Blank({super.key, required this.icon, required this.title, required this.text, this.action, this.onAction});
  final Ic icon;
  final String title, text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.soft),
            child: RIcon(icon, size: 30, color: c.ink),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: T.of(24, 750, color: c.ink, height: 1.15, track: -.02),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: T.of(16, 450, color: c.sub, height: 1.4),
          ),
          if (action != null) ...[const SizedBox(height: 22), RButton(action!, onTap: onAction, expand: false)],
        ],
      ),
    );
  }
}

/// A sheet from the bottom. It can be caught and pulled back down.
Future<V?> showSheet<V>(BuildContext context, {required WidgetBuilder builder, bool dismissible = true}) =>
    showModalBottomSheet<V>(
      context: context,
      isScrollControlled: true,
      isDismissible: dismissible,
      enableDrag: dismissible,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.c.shade,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 380),
        reverseDuration: Duration(milliseconds: 260),
        curve: Motion.sheet,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (ctx) => SheetBody(handle: dismissible, child: builder(ctx)),
    );

class SheetBody extends StatelessWidget {
  const SheetBody({
    super.key,
    required this.child,
    this.handle = true,
    this.padding = const EdgeInsets.fromLTRB(20, 10, 20, 0),
  });
  final Widget child;
  final bool handle;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bottom = math.max(MediaQuery.paddingOf(context).bottom, 16.0) + 8;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Corner.sheet)),
        ),
        child: SingleChildScrollView(
          padding: padding.copyWith(bottom: bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (handle)
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(color: c.lineStrong, borderRadius: BorderRadius.circular(3)),
                  ),
                )
              else
                const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks before doing something that matters. Gives back true only on a yes.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String yes,
  String no = 'Go back',
  bool danger = false,
}) async {
  HapticFeedback.selectionClick();
  final said = await showSheet<bool>(
    context,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: T.heading.copyWith(color: ctx.c.ink)),
        const SizedBox(height: 8),
        Text(text, style: T.of(16, 450, color: ctx.c.sub, height: 1.4)),
        const SizedBox(height: 22),
        RButton(yes, look: danger ? Look.danger : Look.main, onTap: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 10),
        RButton(no, look: Look.outline, onTap: () => Navigator.pop(ctx, false)),
      ],
    ),
  );
  return said ?? false;
}

/// A grey block that breathes while real content loads.
class Bone extends StatefulWidget {
  const Bone({super.key, this.width, required this.height, this.radius = 8});
  final double? width;
  final double height, radius;

  @override
  State<Bone> createState() => _BoneState();
}

class _BoneState extends State<Bone> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), lowerBound: .45)
    ..repeat(reverse: true);

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _run,
    child: Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(color: context.c.line, borderRadius: BorderRadius.circular(widget.radius)),
    ),
  );
}
