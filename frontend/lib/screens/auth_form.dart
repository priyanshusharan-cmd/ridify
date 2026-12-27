import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants.dart';
import '../services/auth_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/press.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import 'root_screen.dart' show Account;

/// Log in and sign up. One form: what they share stays where it is and keeps
/// what was typed, the rest slides in or out.
class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.signup,
    required this.leaving,
    required this.lift,
    required this.onSwitch,
    required this.onSignedIn,
  });

  final bool signup;
  final bool leaving;

  /// How far the form has moved up to clear the keyboard. The film moves along.
  final double lift;
  final ValueChanged<bool> onSwitch;
  final ValueChanged<Account> onSignedIn;

  /// Where the form starts: as low as it fits, so the film gets the rest.
  static double topFor(Size screen, EdgeInsets safe, {required bool signup}) {
    final form = signup ? _signupHeight : _loginHeight;
    return math.max(
      safe.top + 96,
      math.min(screen.height * (signup ? .348 : .402), screen.height - form - math.max(safe.bottom, 12)),
    );
  }

  static const _loginHeight = 412.0, _signupHeight = 470.0;

  /// Enough to keep the main button above the keyboard, but never so much that
  /// the first line goes under the clock.
  static double liftFor(Size screen, EdgeInsets safe, double keys, {required bool signup}) {
    if (keys <= 0) return 0;
    final top = topFor(screen, safe, signup: signup);
    final end = top + (signup ? _signupHeight : _loginHeight) - 42;
    return (end - (screen.height - keys)).clamp(0, math.max(0, top - safe.top - 6)).toDouble();
  }

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> with SingleTickerProviderStateMixin {
  late final _mode = AnimationController(vsync: this, duration: Motion.slow, value: widget.signup ? 1 : 0);
  final _scroll = ScrollController();

  final _name = TextEditingController();
  final _age = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _ageAt = FocusNode(), _emailAt = FocusNode(), _passwordAt = FocusNode(), _codeAt = FocusNode();

  bool _byCode = false;
  bool _busy = false;
  bool _sending = false;
  bool _sent = false;
  bool _hide = true;

  Timer? _tick;
  int _wait = 0;
  // The wait applies to one address; after a typo the right one works at once
  String _waitFor = '';

  @override
  void initState() {
    super.initState();
    _email.addListener(_emailChanged);
  }

  @override
  void didUpdateWidget(AuthForm old) {
    super.didUpdateWidget(old);
    if (old.signup != widget.signup) {
      _mode.duration = Motion.calm(context) ? const Duration(milliseconds: 1) : Motion.slow;
      widget.signup ? _mode.forward() : _mode.reverse();
      _sent = false;
      _code.clear();
      if (_scroll.hasClients && _scroll.offset != 0) _scroll.animateTo(0, duration: Motion.base, curve: Motion.out);
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _mode.dispose();
    _scroll.dispose();
    for (final t in [_name, _age, _email, _password, _code]) {
      t.dispose();
    }
    for (final f in [_ageAt, _emailAt, _passwordAt, _codeAt]) {
      f.dispose();
    }
    super.dispose();
  }

  void _emailChanged() {
    if (_wait == 0 || _email.text.trim().toLowerCase() == _waitFor) return;
    _tick?.cancel();
    setState(() {
      _wait = 0;
      _sent = false;
    });
  }

  void _startWait(int seconds) {
    if (!mounted) return;
    _waitFor = _email.text.trim().toLowerCase();
    setState(() => _wait = seconds);
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait > 0 ? _wait-- : t.cancel());
    });
  }

  static bool _isEmail(String s) => RegExp(r'^[^\s@]+@[^\s@]+\.[a-zA-Z]{2,}$').hasMatch(s);

  void _no(String text) => mounted ? Toast.bad(context, text) : null;

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (widget.signup) {
      if (_name.text.trim().isEmpty || _age.text.trim().isEmpty) return _no('Add your name and age first.');
      if (_password.text.trim().length < 8) return _no('Use a password of at least 8 characters.');
    }
    if (email.isEmpty) return _no('Add your email first.');
    if (!_isEmail(email)) return _no('That email doesn’t look right.');

    setState(() => _sending = true);
    try {
      widget.signup ? await AuthService.requestSignupOtp(email) : await AuthService.requestLoginOtp(email);
      if (!mounted) return;
      Toast.good(context, 'Code sent to $email');
      setState(() => _sent = true);
      _startWait(10 * 60);
      _codeAt.requestFocus(); // the code is what comes next
    } catch (e) {
      final text = e.toString().replaceAll('Exception: ', '');
      _no(text);
      final mins = int.tryParse(RegExp(r'wait (\d+) minute').firstMatch(text)?.group(1) ?? '') ?? 0;
      if (mins > 0) _startWait(mins * 60);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim(), password = _password.text.trim(), code = _code.text.trim();
    if (email.isEmpty) return _no('Add your email.');
    if (!_isEmail(email)) return _no('That email doesn’t look right.');
    if (widget.signup) {
      if (_name.text.trim().isEmpty || _age.text.trim().isEmpty) return _no('Add your name and age.');
      if (password.length < 8) return _no('Use a password of at least 8 characters.');
      if (code.isEmpty) {
        return _no(_sent ? 'Type the code we sent to your email.' : 'Tap Send code to check your email.');
      }
    } else if (_byCode ? code.isEmpty : password.isEmpty) {
      return _no(_byCode ? 'Type the code from your email.' : 'Type your password.');
    }

    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final user = widget.signup
          ? await AuthService.register(_name.text.trim(), _age.text.trim(), email, password, code)
          : _byCode
          ? await AuthService.login(email, '', otp: code)
          : await AuthService.login(email, password);
      if (!mounted) return;
      HapticFeedback.lightImpact();
      widget.onSignedIn(Account.fromServer(user));
    } catch (e) {
      _no(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context), safe = MediaQuery.viewPaddingOf(context);
    final keys = MediaQuery.viewInsetsOf(context).bottom;
    final low = AuthForm.topFor(screen, safe, signup: false), high = AuthForm.topFor(screen, safe, signup: true);
    final c = context.c;

    final sendLabel = _wait > 0
        ? '${(_wait ~/ 60).toString().padLeft(2, '0')}:${(_wait % 60).toString().padLeft(2, '0')}'
        : (_sent ? 'Resend' : 'Send code');
    final codeField = RField(
      label: 'Code from your email',
      icon: Ic.key,
      controller: _code,
      focus: _codeAt,
      hint: '6 digits',
      keyboard: TextInputType.number,
      maxLength: 6,
      formatters: [FilteringTextInputFormatter.digitsOnly],
      autofill: const [AutofillHints.oneTimeCode],
      action: TextInputAction.done,
      onSubmitted: (_) => _submit(),
      trailing: RButton(
        sendLabel,
        onTap: _wait > 0 ? null : _sendCode,
        look: Look.quiet,
        height: 44,
        expand: false,
        busy: _sending,
        fontSize: 15,
      ),
    );
    final passwordField = RField(
      label: 'Password',
      icon: Ic.lock,
      controller: _password,
      focus: _passwordAt,
      next: widget.signup ? _codeAt : null,
      hidden: _hide,
      hint: widget.signup ? 'At least 8 characters' : null,
      maxLength: kMaxFieldLength,
      keyboard: _hide ? null : TextInputType.visiblePassword,
      autofill: [widget.signup ? AutofillHints.newPassword : AutofillHints.password],
      action: widget.signup ? TextInputAction.next : TextInputAction.done,
      onSubmitted: widget.signup ? null : (_) => _submit(),
      trailing: Pressable(
        label: _hide ? 'Show password' : 'Hide password',
        radius: 22,
        onTap: () => setState(() => _hide = !_hide),
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: Swap(
              child: RIcon(_hide ? Ic.eye : Ic.eyeoff, key: ValueKey(_hide), size: 21, color: c.sub),
            ),
          ),
        ),
      ),
    );

    return IgnorePointer(
      ignoring: widget.leaving,
      child: AnimatedOpacity(
        opacity: widget.leaving ? 0 : 1,
        duration: const Duration(milliseconds: 180),
        child: Padding(
          padding: EdgeInsets.only(bottom: keys),
          child: AnimatedBuilder(
            animation: _mode,
            builder: (context, _) {
              final t = Motion.move.transform(_mode.value);
              return SingleChildScrollView(
                controller: _scroll,
                physics: keys > 0 ? const ClampingScrollPhysics() : const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(kGutter, low + (high - low) * t - widget.lift, kGutter, 12),
                child: AutofillGroup(
                  // Offering to save the password waits for a log in that worked
                  onDisposeAction: AutofillContextAction.cancel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Arrive(
                        delay: const Duration(milliseconds: 480),
                        child: Stack(
                          children: [
                            _Fade(
                              show: 1 - _mode.value,
                              child: Text('Welcome back', style: T.hero.copyWith(color: c.ink)),
                            ),
                            _Fade(
                              show: _mode.value,
                              child: Text(
                                'Create your account',
                                maxLines: 1,
                                style: T.of(34, 750, color: c.ink, height: 1.18, track: -.03),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _Slide(
                        show: t,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: RField(
                                  label: 'Full name',
                                  icon: Ic.user,
                                  controller: _name,
                                  maxLength: kMaxFieldLength,
                                  capitals: TextCapitalization.words,
                                  autofill: const [AutofillHints.name],
                                  next: _ageAt,
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 118,
                                child: RField(
                                  label: 'Age',
                                  icon: Ic.cake,
                                  controller: _age,
                                  focus: _ageAt,
                                  next: _emailAt,
                                  maxLength: 3,
                                  keyboard: TextInputType.number,
                                  formatters: [FilteringTextInputFormatter.digitsOnly],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Arrive(
                        delay: const Duration(milliseconds: 530),
                        child: RField(
                          label: 'Email',
                          icon: Ic.mail,
                          controller: _email,
                          focus: _emailAt,
                          next: _byCode && !widget.signup ? _codeAt : _passwordAt,
                          hint: 'you@college.edu',
                          maxLength: kMaxFieldLength,
                          keyboard: TextInputType.emailAddress,
                          autofill: const [AutofillHints.email, AutofillHints.username],
                        ),
                      ),
                      SizedBox(height: 14 - 4 * t),
                      _Slide(
                        show: 1 - t,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Arrive(
                            delay: const Duration(milliseconds: 570),
                            child: Choice<bool>(
                              options: const {false: 'Password', true: 'Email code'},
                              value: _byCode,
                              onChanged: (v) => setState(() => _byCode = v),
                            ),
                          ),
                        ),
                      ),
                      Arrive(
                        delay: const Duration(milliseconds: 600),
                        child: Swap(
                          child: KeyedSubtree(
                            key: ValueKey(_byCode && !widget.signup),
                            child: _byCode && !widget.signup ? codeField : passwordField,
                          ),
                        ),
                      ),
                      if (widget.signup || _mode.value > 0)
                        _Slide(
                          show: t,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: _byCode && !widget.signup ? const SizedBox(height: 62) : codeField,
                          ),
                        ),
                      const SizedBox(height: 14),
                      Arrive(
                        delay: const Duration(milliseconds: 625),
                        child: RButton(widget.signup ? 'Create account' : 'Log in', onTap: _submit, busy: _busy),
                      ),
                      const SizedBox(height: 6),
                      Arrive(
                        delay: const Duration(milliseconds: 645),
                        child: Swap(
                          child: _Other(
                            key: ValueKey(widget.signup),
                            ask: widget.signup ? 'Already have an account?' : 'New to Ridify?',
                            act: widget.signup ? 'Log in' : 'Create an account',
                            onTap: () => widget.onSwitch(!widget.signup),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Other extends StatelessWidget {
  const _Other({super.key, required this.ask, required this.act, required this.onTap});
  final String ask, act;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text('$ask ', style: T.of(16, 450, color: context.c.sub)),
      Pressable(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            widthFactor: 1,
            child: Text(
              act,
              style: T
                  .of(16, 700, color: context.c.ink)
                  .copyWith(decoration: TextDecoration.underline, decorationThickness: 1.6),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Fade extends StatelessWidget {
  const _Fade({required this.show, required this.child});
  final double show;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final o = Curves.easeOut.transform(((show - .45) / .55).clamp(0, 1));
    return ExcludeSemantics(
      excluding: show < .5,
      child: Opacity(opacity: o, child: child),
    );
  }
}

/// Opens and closes a row, fading it while there is little room.
class _Slide extends StatelessWidget {
  const _Slide({required this.show, required this.child});
  final double show;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (show <= 0) return const SizedBox(width: double.infinity);
    return ExcludeFocus(
      excluding: show < 1,
      child: ClipRect(
        clipBehavior: show < 1 ? Clip.hardEdge : Clip.none,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: show,
          child: Opacity(opacity: ((show - .35) / .65).clamp(0, 1), child: child),
        ),
      ),
    );
  }
}
