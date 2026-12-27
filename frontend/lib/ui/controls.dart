import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'icons.dart';
import 'motion.dart';
import 'press.dart';
import 'tokens.dart';

enum Look { main, good, quiet, outline, danger }

/// The app's button. One [Look.main] button per screen.
class RButton extends StatelessWidget {
  const RButton(
    this.text, {
    super.key,
    required this.onTap,
    this.look = Look.main,
    this.height = 56,
    this.icon,
    this.busy = false,
    this.expand = true,
    this.fontSize,
    this.ink,
    this.round = false,
  });

  /// The large button used while driving: readable and easy to hit at a glance.
  const RButton.drive(this.text, {super.key, required this.onTap, this.look = Look.main, this.busy = false, this.icon})
    : height = 76,
      ink = null,
      round = false,
      expand = true,
      fontSize = 22;

  final String text;
  final VoidCallback? onTap;
  final Look look;
  final double height;
  final Ic? icon;
  final bool busy;
  final bool expand;
  final double? fontSize;

  /// Another colour for the words, such as red for taking something away.
  final Color? ink;

  /// Fully round ends, for a button that floats over a list.
  final bool round;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (Color fill, Color tone) = switch (look) {
      Look.main => (c.accent, c.onAccent),
      Look.good => (c.go, c.bg),
      Look.quiet => (c.soft, c.ink),
      Look.outline => (c.bg, c.ink),
      Look.danger => (c.badSoft, c.bad),
    };
    final ink = this.ink ?? tone;
    final off = onTap == null && !busy;
    final radius = height > 48 && !round ? Corner.control : height / 2;
    final content = Row(
      key: ValueKey(text),
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[RIcon(icon!, size: 20, color: ink, weight: 2.1), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: T.of(fontSize ?? (height > 50 ? 18 : 16), 700, color: ink, height: 1.2),
          ),
        ),
      ],
    );
    return Pressable(
      onTap: busy ? null : onTap,
      radius: radius,
      child: AnimatedOpacity(
        opacity: off ? .4 : 1,
        duration: Motion.fast,
        child: Container(
          height: height,
          width: expand ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: height > 48 ? 18 : 16),
          alignment: expand ? Alignment.center : null,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
            border: look == Look.outline ? Border.all(color: c.line, width: 1.5) : null,
          ),
          child: Center(
            widthFactor: expand ? null : 1,
            child: Swap(
              child: busy ? Dots(key: const ValueKey('busy'), color: ink) : content,
            ),
          ),
        ),
      ),
    );
  }
}

/// A round icon button. Always at least 44 points.
class RoundButton extends StatelessWidget {
  const RoundButton(
    this.icon, {
    super.key,
    required this.label,
    required this.onTap,
    this.size = 46,
    this.floating = false,
    this.fill,
    this.ink,
    this.iconSize = 21,
    this.badge = 0,
  });

  final Ic icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final bool floating;
  final Color? fill;
  final Color? ink;
  final double iconSize;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      label: badge > 0 ? '$label, $badge new' : label,
      scale: .92,
      radius: size / 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill ?? (floating ? c.bg : c.soft),
              boxShadow: floating
                  ? const [BoxShadow(color: Color(0x2E000000), blurRadius: 12, offset: Offset(0, 3))]
                  : null,
            ),
            child: RIcon(icon, size: iconSize, color: ink ?? c.ink, weight: icon == Ic.more ? 4 : 2),
          ),
          if (badge > 0) Positioned(top: -3, right: -3, child: CountDot(badge)),
        ],
      ),
    );
  }
}

/// The small red count on a tab or button.
class CountDot extends StatelessWidget {
  const CountDot(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 18),
    height: 18,
    padding: const EdgeInsets.symmetric(horizontal: 5),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: context.c.bad, borderRadius: BorderRadius.circular(9)),
    child: Text(
      count > 99 ? '99+' : '$count',
      textScaler: TextScaler.noScaling,
      style: T.of(12, 750, color: Colors.white, height: 1.1),
    ),
  );
}

/// Three quiet dots: something is on its way.
class Dots extends StatefulWidget {
  const Dots({super.key, this.color, this.size = 8});
  final Color? color;
  final double size;

  @override
  State<Dots> createState() => _DotsState();
}

class _DotsState extends State<Dots> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: CustomPaint(
      size: Size(widget.size * 4.2, widget.size),
      painter: _DotsPainter(_run, widget.color ?? context.c.ink, widget.size / 2),
    ),
  );
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.run, this.color, this.r) : super(repaint: run);
  final Animation<double> run;
  final Color color;
  final double r;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final t = (run.value - i * .16) % 1;
      final glow = t < .5 ? Curves.easeInOut.transform(1 - (t - .25).abs() * 4 < 0 ? 0 : 1 - (t - .25).abs() * 4) : 0.0;
      canvas.drawCircle(
        Offset(r + i * r * 3.2, size.height / 2),
        r * (.82 + .18 * glow),
        Paint()..color = color.withValues(alpha: .28 + .72 * glow),
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.color != color || old.r != r;
}

/// A text field with its label inside, above what is typed.
class RField extends StatefulWidget {
  const RField({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.hint,
    this.keyboard,
    this.action,
    this.hidden = false,
    this.trailing,
    this.maxLength,
    this.formatters,
    this.autofill,
    this.onChanged,
    this.onSubmitted,
    this.focus,
    this.enabled = true,
    this.capitals = TextCapitalization.none,
    this.maxLines = 1,
    this.next,
  });

  final String label;
  final TextEditingController controller;
  final Ic? icon;
  final String? hint;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final bool hidden;
  final Widget? trailing;
  final int? maxLength;
  final List<TextInputFormatter>? formatters;
  final Iterable<String>? autofill;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focus;
  final bool enabled;
  final TextCapitalization capitals;
  final int maxLines;

  /// The field the keyboard's "next" key goes to.
  final FocusNode? next;

  @override
  State<RField> createState() => _RFieldState();
}

class _RFieldState extends State<RField> {
  FocusNode? _own;
  FocusNode get _focus => widget.focus ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
  }

  void _refresh() => mounted ? setState(() {}) : null;

  @override
  void dispose() {
    widget.focus?.removeListener(_refresh);
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final on = _focus.hasFocus;
    // The whole box counts as the field, so going from one to the next never
    // closes the keyboard in between
    return TextFieldTapRegion(
      child: GestureDetector(
        onTap: widget.enabled ? _focus.requestFocus : null,
        child: AnimatedContainer(
          duration: Motion.press,
          curve: Motion.out,
          constraints: const BoxConstraints(minHeight: 62),
          padding: EdgeInsets.fromLTRB(14, 8, widget.trailing == null ? 14 : 8, 8),
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(Corner.control),
            border: Border.all(color: on ? c.ink : c.line, width: 1.5),
          ),
          child: Row(
            children: [
              if (widget.icon != null) ...[
                RIcon(widget.icon!, size: 20, color: on ? c.ink : c.sub),
                const SizedBox(width: 13),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.label, style: T.of(14, 450, color: c.sub, height: 1.2)),
                    TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      enabled: widget.enabled,
                      obscureText: widget.hidden,
                      keyboardType: widget.keyboard,
                      textInputAction: widget.action ?? (widget.next == null ? null : TextInputAction.next),
                      textCapitalization: widget.capitals,
                      autofillHints: widget.autofill,
                      maxLength: widget.maxLength,
                      maxLines: widget.maxLines,
                      minLines: 1,
                      inputFormatters: widget.formatters,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      onEditingComplete: widget.next?.requestFocus,
                      // When the finger lifts, not when it lands: closing the keyboard
                      // moves the form, and the button would slip away from under it.
                      // Another field that was tapped keeps the keyboard open.
                      onTapOutside: (_) {},
                      onTapUpOutside: (_) => Future(() => mounted && _focus.hasPrimaryFocus ? _focus.unfocus() : null),
                      autocorrect: !widget.hidden && widget.keyboard != TextInputType.emailAddress,
                      // The phone's own font for the dots: ours draws them square
                      style: T
                          .of(17, 600, color: c.ink, height: 1.3)
                          .copyWith(fontFamily: widget.hidden ? 'system' : null),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        contentPadding: const EdgeInsets.only(top: 1),
                        counterText: '',
                        border: InputBorder.none,
                        hintText: widget.hint,
                        hintStyle: T.of(17, 450, color: c.sub, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.trailing != null) ...[const SizedBox(width: 8), widget.trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// A sliding choice between a few options.
class Choice<V> extends StatelessWidget {
  const Choice({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.height = 50,
    this.icons,
  });

  final Map<V, String> options;
  final V value;
  final ValueChanged<V> onChanged;
  final double height;

  /// A picture above each word.
  final Map<V, Ic>? icons;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final keys = options.keys.toList();
    final at = keys.indexOf(value).clamp(0, keys.length - 1);
    return Container(
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(Corner.control)),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: Alignment(keys.length == 1 ? 0 : -1 + 2 * at / (keys.length - 1), 0),
            duration: Motion.base,
            curve: Motion.out,
            child: FractionallySizedBox(
              widthFactor: 1 / keys.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.bg,
                  borderRadius: BorderRadius.circular(Corner.control - 3),
                  boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 4, offset: Offset(0, 1))],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final k in keys)
                Expanded(
                  child: Pressable(
                    selected: k == value,
                    radius: Corner.control - 3,
                    onTap: () {
                      if (k == value) return;
                      HapticFeedback.selectionClick();
                      onChanged(k);
                    },
                    child: SizedBox.expand(
                      child: Center(
                        child: icons == null
                            ? Text(
                                options[k]!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: T.of(15, 700, color: c.ink, height: 1.2),
                              )
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    RIcon(icons![k]!, size: 20, color: k == value ? c.ink : c.sub),
                                    const SizedBox(height: 4),
                                    Text(
                                      options[k]!,
                                      style: T.of(13.5, 700, color: k == value ? c.ink : c.sub, height: 1.2),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A row of pill-shaped filters.
class Chips<V> extends StatelessWidget {
  const Chips({super.key, required this.options, required this.value, required this.onChanged});
  final Map<V, String> options;
  final V value;
  final ValueChanged<V> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final e in options.entries)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Pressable(
              selected: e.key == value,
              radius: 22,
              onTap: () {
                if (e.key == value) return;
                HapticFeedback.selectionClick();
                onChanged(e.key);
              },
              child: AnimatedContainer(
                duration: Motion.fast,
                curve: Motion.out,
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 17),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: e.key == value ? c.accent : c.soft,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: AnimatedDefaultTextStyle(
                  duration: Motion.fast,
                  style: T.of(15, 700, color: e.key == value ? c.onAccent : c.ink, height: 1.2),
                  child: Text(e.value),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Minus, a number, plus. Holding a button keeps counting.
class Stepper2 extends StatelessWidget {
  const Stepper2({
    super.key,
    required this.value,
    required this.onLess,
    required this.onMore,
    this.name = 'seats',
  });
  final String value;
  final VoidCallback? onLess;
  final VoidCallback? onMore;
  final String name;

  @override
  Widget build(BuildContext context) {
    final number = SizedBox(
      width: 40,
      height: 48,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: T.figure(26, color: context.c.ink),
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HoldButton(Ic.minus, label: 'Fewer $name', onStep: onLess),
        number,
        _HoldButton(Ic.plus, label: 'More $name', onStep: onMore),
      ],
    );
  }
}

class _HoldButton extends StatefulWidget {
  const _HoldButton(this.icon, {required this.label, required this.onStep});
  final Ic icon;
  final String label;
  final VoidCallback? onStep;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  Timer? _repeat;

  void _step() {
    if (widget.onStep == null) return _stop();
    HapticFeedback.selectionClick();
    widget.onStep!();
  }

  void _hold() {
    _step();
    _repeat = Timer.periodic(const Duration(milliseconds: 110), (_) => mounted ? _step() : _stop());
  }

  void _stop() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onLongPressStart: widget.onStep == null ? null : (_) => _hold(),
    onLongPressEnd: (_) => _stop(),
    onLongPressCancel: _stop,
    child: RoundButton(
      widget.icon,
      label: widget.label,
      size: 44,
      onTap: widget.onStep == null ? null : _step,
      ink: widget.onStep == null ? context.c.lineStrong : null,
    ),
  );
}
