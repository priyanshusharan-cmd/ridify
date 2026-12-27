import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../services/config_service.dart';
import '../services/health_service.dart';
import '../services/token_service.dart';
import '../ui/controls.dart';
import '../ui/film.dart';
import '../ui/motion.dart';
import '../ui/press.dart';
import '../ui/tokens.dart';
import 'auth_form.dart';
import 'home_screen.dart';

enum Stage { splash, login, signup, home }

/// Who is signed in.
class Account {
  const Account({
    required this.name,
    required this.age,
    required this.email,
    this.isAdmin = false,
    this.verification = 'none',
  });
  final String name, age, email, verification;
  final bool isAdmin;

  factory Account.fromServer(Map<String, dynamic> u) => Account(
    name: (u['name'] ?? 'Unknown').toString(),
    age: (u['age'] ?? '').toString(),
    email: (u['email'] ?? '').toString(),
    isAdmin: u['isAdmin'] == true,
    verification: (u['verificationStatus'] ?? 'none').toString(),
  );

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('user_name', name);
    await p.setString('user_age', age);
    await p.setString('user_email', email);
    await p.setBool('is_admin', isAdmin);
    await p.setString('verification_status', verification);
  }

  /// The person who was signed in last time, if they still are.
  static Future<Account?> saved() async {
    final p = await SharedPreferences.getInstance();
    final name = p.getString('user_name'), age = p.getString('user_age'), email = p.getString('user_email');
    if (name == null || age == null || email == null || !await TokenService.hasSession()) return null;
    return Account(
      name: name,
      age: age,
      email: email,
      isAdmin: p.getBool('is_admin') ?? false,
      verification: p.getString('verification_status') ?? 'none',
    );
  }
}

/// The first page, and the one everything else opens on top of.
///
/// Splash, log in, sign up and home are stages of this one page, so the same
/// film keeps running underneath and nothing cuts.
class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  static final _key = GlobalKey<_RootScreenState>();
  static Widget page() => RootScreen(key: _key);

  /// Signed out, by choice or by the server: back to log in from anywhere.
  static void signedOut() {
    navigatorKey.currentState?.popUntil((r) => r.isFirst);
    _key.currentState?._leave();
  }

  @override
  State<RootScreen> createState() => _RootScreenState();
}

/// Where everything sits at one stage. Two of these blend during a move.
@immutable
class _Pose {
  const _Pose({
    required this.cut,
    required this.word,
    required this.scale,
    required this.ink,
    required this.line,
    required this.edge,
    required this.veil,
  });
  final double cut; // lower edge of the film
  final Offset word; // the word Ridify
  final double scale, ink; // its size and strength
  final double line; // the line under it
  final double edge, veil; // soft lower edge, light behind the clock
}

class _RootScreenState extends State<RootScreen> with SingleTickerProviderStateMixin {
  late final _move = AnimationController(vsync: this, duration: Motion.opening, value: 1)
    // The form goes for good once it is out of sight
    ..addStatusListener((s) => s.isCompleted && _stage == Stage.home && mounted ? setState(() {}) : null);
  Stage _stage = Stage.splash;
  Stage _from = Stage.splash;
  Account? _account;

  /// The log in form is being drawn ahead of time.
  bool _warm = false;

  /// How far the page under the film has been scrolled or pulled.
  final _shift = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    // The phone keeps showing its launch picture until the same picture is
    // ready here, so nothing flashes white in between
    WidgetsBinding.instance.deferFirstFrame();
    _open();
  }

  bool _shown = false;

  /// What the splash says about the server, if it takes longer than the splash.
  _Server _server = _Server.fine;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final calm = Motion.calm(context);
    MountainFilm.instance.load(calm: calm);
    if (!_shown) {
      _shown = true;
      _reveal();
    }
    // Covered by another page: the film rests too
    MountainFilm.instance.covered = !TickerMode.valuesOf(context).enabled;
    MountainFilm.instance.typing = MediaQuery.viewInsetsOf(context).bottom > 80;
  }

  /// The phone shows the logo until the car is on the move, so the splash never
  /// stands still. The pictures are only for when there is no film.
  Future<void> _reveal() async {
    unawaited(precacheImage(const AssetImage('assets/film/rest.webp'), context));
    await Future.wait([
      precacheImage(
        const AssetImage('assets/film/drive.webp'),
        context,
      ).timeout(const Duration(milliseconds: 700), onTimeout: () {}),
      MountainFilm.instance.moving(),
    ]);
    WidgetsBinding.instance.allowFirstFrame();
    _visible.complete();
  }

  final _visible = Completer<void>();

  Future<void> _open() async {
    // Render puts the server to sleep. The splash wakes it and waits for it,
    // so log in and home work the moment they open.
    var awake = HealthService().waitUntilAwake();
    final account = await Account.saved();
    await _visible.future;
    final started = DateTime.now();
    if (account == null) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (mounted) setState(() => _warm = true);
    }
    final left = const Duration(milliseconds: 1700) - DateTime.now().difference(started);
    if (left > Duration.zero) await Future<void>.delayed(left);
    if (!mounted) return;
    while (true) {
      BackendStatus? status;
      final slow = Timer(const Duration(milliseconds: 250), () => _say(_Server.connecting));
      final asleep = Timer(const Duration(seconds: 6), () => _say(_Server.waking));
      status = await awake;
      slow.cancel();
      asleep.cancel();
      if (!mounted) return;
      if (status == BackendStatus.up) break;
      _say(status == BackendStatus.unreachable ? _Server.away : _Server.trouble);
      // Tries again on a tap, and by itself: the internet may be back
      final again = _again = Completer<void>();
      await again.future.timeout(const Duration(seconds: 8), onTimeout: () {});
      if (!mounted) return;
      _say(_Server.connecting);
      awake = HealthService().waitUntilAwake();
    }
    _say(_Server.fine);
    unawaited(ConfigService.fetchConfig());
    _warm = false;
    _account = account;
    _go(account == null ? Stage.login : Stage.home);
  }

  /// Done when someone taps Try again.
  Completer<void>? _again;

  void _say(_Server now) {
    if (mounted && _server != now) setState(() => _server = now);
  }

  void _go(Stage next) {
    if (next == _stage) return;
    setState(() {
      _from = _stage;
      _stage = next;
    });
    if (next == Stage.home) {
      FocusManager.instance.primaryFocus?.unfocus();
      // Off again for a moment, then it stops for good
      MountainFilm.instance.during(Future<void>.delayed(const Duration(milliseconds: 700)));
    }
    // Log in and sign up have the car standing, home lets it come to a stop
    MountainFilm.instance.rest();
    final small = {_from, next}.containsAll(const [Stage.login, Stage.signup]);
    _move.duration = Motion.calm(context) ? const Duration(milliseconds: 1) : (small ? Motion.slow : Motion.opening);
    _move.forward(from: 0);
  }

  void _enter(Account account) {
    TextInput.finishAutofillContext();
    unawaited(account.save());
    _account = account;
    _go(Stage.home);
  }

  void _leave() {
    if (!mounted || _stage == Stage.login) return;
    _shift.value = 0;
    MountainFilm.instance.covered = false;
    _go(Stage.login);
    setState(() => _account = null);
  }

  @override
  void dispose() {
    _move.dispose();
    _shift.dispose();
    super.dispose();
  }

  _Pose _pose(Stage s, Size screen, EdgeInsets safe) {
    final small = Offset(kGutter + 2, safe.top + 12);
    return switch (s) {
      Stage.splash => _Pose(
        cut: FilmStage.heightFor(screen),
        word: Offset(26, math.max(safe.top + 40, screen.height * .123)),
        scale: 1,
        ink: 1,
        line: 1,
        edge: 0,
        veil: 0,
      ),
      Stage.login => _Pose(
        cut: AuthForm.topFor(screen, safe, signup: false) + 2,
        word: small,
        scale: .34,
        ink: 0,
        line: 0,
        edge: 1,
        veil: .7,
      ),
      Stage.signup => _Pose(
        cut: AuthForm.topFor(screen, safe, signup: true) + 4,
        word: small,
        scale: .34,
        ink: 0,
        line: 0,
        edge: 1,
        veil: .7,
      ),
      Stage.home => _Pose(
        cut: HomeScreen.cutFor(screen, safe),
        word: small,
        scale: .34,
        ink: 1,
        line: 0,
        edge: 1,
        veil: 1,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.viewPaddingOf(context);
    final signup = _stage == Stage.home ? _from == Stage.signup : _stage == Stage.signup;
    // Form and film clear the keyboard together, in the same frame
    final lift = AuthForm.liftFor(screen, safe, MediaQuery.viewInsetsOf(context).bottom, signup: signup);
    final a = _pose(_from, screen, safe), b = _pose(_stage, screen, safe);
    final c = context.c;
    final word = Text(
      'Ridify',
      textScaler: TextScaler.noScaling,
      style: T.of(88, 800, color: c.ink, height: 1, track: -.05),
    );
    final line = Text(
      'Share the road. Split the cost.',
      textScaler: TextScaler.noScaling,
      style: T.of(20, 600, color: const Color(0xFF1A1A1A), height: 1.3),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: c.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: PopScope(
        canPop: _stage != Stage.signup,
        onPopInvokedWithResult: (done, _) => done ? null : _go(Stage.login),
        child: Material(
          color: c.bg,
          child: ClipRect(
            child: Stack(
              children: [
                // The form is drawn once behind the film, where nobody sees it.
                // Its letters are ready then, and it can slide up without a hitch.
                if (_warm && MountainFilm.instance.ready)
                  Positioned.fill(
                    key: const ValueKey('warm'),
                    child: ExcludeSemantics(
                      child: ExcludeFocus(
                        child: MediaQuery(
                          data: MediaQuery.of(context).copyWith(disableAnimations: true),
                          child: AuthForm(signup: false, leaving: false, lift: 0, onSwitch: (_) {}, onSignedIn: (_) {}),
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  key: const ValueKey('film'),
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_move, _shift]),
                    builder: (context, _) {
                      final t = Motion.move.transform(_move.value);
                      final quick = Curves.easeOut.transform((_move.value * 3).clamp(0, 1));
                      double mix(double x, double y, [double? k]) => x + (y - x) * (k ?? t);
                      final cut =
                          mix(a.cut, b.cut) + _shift.value - (_stage == Stage.home && _from == Stage.home ? 0 : lift);
                      final edge = mix(a.edge, b.edge, (_move.value * 6).clamp(0, 1));
                      final at = Offset.lerp(a.word, b.word, t)!;
                      final ink = mix(a.ink, b.ink, quick), under = mix(a.line, b.line, quick);
                      final veil = math.max(
                        mix(a.veil, b.veil, Curves.easeOut.transform((_move.value * 2).clamp(0, 1))),
                        (lift / 120).clamp(0.0, 1.0),
                      );
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: FilmStage(cut: cut, edge: edge),
                          ),
                          if (veil > 0)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              height: safe.top + 104,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    stops: const [.2, 1],
                                    colors: [Color.fromRGBO(255, 255, 255, .96 * veil), const Color(0x00FFFFFF)],
                                  ),
                                ),
                              ),
                            ),
                          if (under > 0)
                            Positioned(
                              left: 26,
                              top: at.dy + 98,
                              child: Opacity(opacity: under, child: line),
                            ),
                          if (ink > 0)
                            Positioned(
                              left: at.dx,
                              top: at.dy + math.min(0, _stage == Stage.home ? _shift.value : 0),
                              child: Transform.scale(
                                scale: mix(a.scale, b.scale),
                                alignment: Alignment.topLeft,
                                child: Opacity(opacity: ink, child: word),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                Positioned(
                  key: const ValueKey('server'),
                  left: 26,
                  right: 16,
                  top: _pose(Stage.splash, screen, safe).word.dy + 126,
                  child: _ServerNote(
                    _stage == Stage.splash ? _server : _Server.fine,
                    onAgain: () => _again?.isCompleted == false ? _again!.complete() : null,
                  ),
                ),
                if (_stage == Stage.login ||
                    _stage == Stage.signup ||
                    (_from != Stage.splash && _from != Stage.home && _move.isAnimating))
                  // The keys sit on the outside: these come and go, and without
                  // them home would be taken for the form and start all over
                  Positioned.fill(
                    key: const ValueKey('auth'),
                    child: AuthForm(
                      signup: signup,
                      leaving: _stage == Stage.home,
                      lift: lift,
                      onSwitch: (signup) => _go(signup ? Stage.signup : Stage.login),
                      onSignedIn: _enter,
                    ),
                  ),
                if (_stage == Stage.home && _account != null)
                  Positioned.fill(
                    key: ValueKey(_account!.email),
                    child: HomeScreen(
                      account: _account!,
                      shift: _shift,
                      late: _from == Stage.splash
                          ? const Duration(milliseconds: 420)
                          : const Duration(milliseconds: 300),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// How reaching the server is going.
enum _Server { fine, connecting, waking, away, trouble }

/// A small line under the slogan while the server isn't there yet.
class _ServerNote extends StatelessWidget {
  const _ServerNote(this.now, {required this.onAgain});
  final _Server now;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1A1A1A);
    final stuck = now == _Server.away || now == _Server.trouble;
    final style = T.of(16, 550, color: ink, height: 1.3);
    final text = switch (now) {
      _Server.fine => '',
      _Server.connecting => 'Connecting to server',
      _Server.waking => 'Waking up the server',
      _Server.away => 'Can’t reach the server.',
      _Server.trouble => 'The server isn’t ready yet.',
    };
    return AnimatedSwitcher(
      duration: Motion.base,
      layoutBuilder: (child, old) => Stack(alignment: Alignment.centerLeft, children: [...old, ?child]),
      child: now == _Server.fine
          ? const SizedBox(height: 48)
          : Semantics(
              key: ValueKey(now),
              liveRegion: true,
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                    ),
                    if (stuck)
                      Pressable(
                        onTap: onAgain,
                        label: 'Try again',
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          child: Text(
                            'Try again',
                            style: style.copyWith(
                              fontVariations: const [FontVariation('wght', 700)],
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: ink,
                            ),
                          ),
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.only(left: 10, top: 2),
                        child: Dots(color: ink, size: 6),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
