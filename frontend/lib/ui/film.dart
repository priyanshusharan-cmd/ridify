import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';
import '../core/power.dart';
import 'motion.dart';

/// What the car on the mountain road is doing.
enum Drive { loading, driving, braking, resting, leaving, still }

/// The mountain drive behind the splash, log in, sign up and home.
///
/// One film for all of them, so moving between those screens never cuts.
/// It is made of two shots:
///  * the drive, eight seconds that repeat without a seam
///  * the stops, one for every second of that road: the car pulls away, is at
///    full speed for a blink, and brakes to a stand at the next one
///
/// Braking was filmed as real slowing down, sixty pictures a second with the
/// blur fading out, so the car looks sharp when it stands. In that blink at
/// full speed both shots show the same, and there the film decides: the answer
/// is in, so stop, or keep driving until it is.
class MountainFilm extends ChangeNotifier with WidgetsBindingObserver {
  MountainFilm._() {
    WidgetsBinding.instance.addObserver(this);
    PowerSaving.instance.addListener(_saveOrPlay);
  }

  static final MountainFilm instance = MountainFilm._();

  static const _loop = 8.0; // seconds in one round of the drive

  /// The road from one stop to the next, in seconds of the second film.
  static const _legs = 8, _leg = 2.1, _still = .2, _full = 1.1;

  /// Where in the round of the drive leg [i] reaches full speed.
  static double _road(int i) => i + .55;

  /// How long before full speed the other film starts, out of sight.
  static const _lead = .5;

  /// The leg the car is on, or will take next.
  int _at = 0;

  /// The leg it should brake on, once somebody asked for a rest.
  int? _aim;

  VideoPlayerController? _drive;
  VideoPlayerController? _stop;
  Drive _state = Drive.loading;
  Drive get state => _state;

  bool _showStop = false;
  bool _wantRest = false;
  int _busy = 0;
  bool _hidden = false;
  bool _asleep = false;
  bool _typing = false;
  bool _calm = false;
  Future<void>? _loading;
  Ticker? _ticker;

  /// Counts the times the film was put to sleep, so that a hand-over can tell
  /// it was interrupted.
  int _cuts = 0;

  /// Where the film was when it last moved, and when that was.
  double _seenAt = -1;
  Duration _seenWhen = Duration.zero;
  int _nudges = 0;

  bool get ready => _drive != null && _state != Drive.still && _state != Drive.loading;
  VideoPlayerController? get drive => _drive;
  VideoPlayerController? get stop => _stop;
  bool get showStop => _showStop;

  /// Nobody is looking at the car, so it shouldn't cost any battery.
  bool get _off => _hidden || _asleep || _typing;

  /// Loads both shots. Safe to call again and again.
  Future<void> load({bool calm = false}) => _loading ??= _load(calm);

  Future<void> _load(bool calm) async {
    _calm = calm;
    if (calm || await PowerSaving.instance.ask()) return _become(Drive.still);
    final options = VideoPlayerOptions(mixWithOthers: true); // never stops someone's music
    try {
      final drive = VideoPlayerController.asset('assets/film/drive.mp4', videoPlayerOptions: options);
      final stop = VideoPlayerController.asset('assets/film/stops.mp4', videoPlayerOptions: options);
      await drive.initialize().timeout(const Duration(seconds: 8));
      await Future.wait([drive.setVolume(0), drive.setLooping(true)]);
      _drive = drive;
      _become(Drive.driving);
      await _play(drive);
      await stop.initialize().timeout(const Duration(seconds: 8));
      await stop.setVolume(0);
      _stop = stop;
      _follow();
    } catch (e) {
      debugPrint('Film not available, showing a picture instead: $e');
      if (_drive == null) _become(Drive.still);
    }
  }

  /// Low Power Mode went on or off while the app is open.
  void _saveOrPlay() {
    if (_calm || _state == Drive.loading) return;
    if (PowerSaving.instance.value) {
      _ticker?.stop();
      _drive?.pause();
      _stop?.pause();
      _become(Drive.still);
    } else if (_drive == null) {
      _loading = null;
      load();
    } else {
      _showStop = false;
      _aim = null;
      _become(Drive.driving);
      _play(_drive!);
      _follow();
    }
  }

  void _become(Drive next) {
    if (_state == next) return;
    _state = next;
    notifyListeners();
  }

  Future<void> _play(VideoPlayerController v) async {
    if (!_off) await v.play();
  }

  /// Let the car come to a stop at the next good place, and stay there.
  void rest() {
    if (_wantRest) return;
    _wantRest = true;
    _follow();
  }

  /// Keep driving for as long as nobody asks for a rest.
  void roll() {
    _wantRest = false;
    _pullAway();
  }

  /// Drives while [work] is running, then lets the car rest again.
  Future<V> during<V>(Future<V> work) async {
    _busy++;
    _pullAway();
    try {
      return await work;
    } finally {
      _busy--;
      _follow();
    }
  }

  /// The film is covered by another screen: stop spending battery on it.
  set covered(bool value) {
    if (_hidden == value) return;
    _hidden = value;
    _wakeOrSleep();
  }

  /// The keyboard is open: the scene holds still while someone types.
  set typing(bool value) {
    if (_typing == value) return;
    _typing = value;
    _wakeOrSleep();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final asleep = state != AppLifecycleState.resumed && state != AppLifecycleState.inactive;
    if (asleep == _asleep) return;
    _asleep = asleep;
    _wakeOrSleep();
  }

  void _wakeOrSleep() {
    if (_drive == null || _state == Drive.still) return;
    if (_off) {
      _cuts++;
      _ticker?.stop();
      _drive!.pause();
      _stop?.pause();
    } else {
      switch (_state) {
        case Drive.driving:
          _drive!.play();
        case Drive.braking || Drive.leaving:
          _stop?.play();
        default:
          break;
      }
      _follow();
    }
  }

  void _pullAway() {
    if (_state == Drive.resting && _stop != null) {
      _become(Drive.leaving);
      _play(_stop!);
      // The drive waits where it would take over, in case the answer is slow
      unawaited(_drive!.seekTo(_ms((_road(_at) - _lead) % _loop)));
    } else if (_state == Drive.driving && !_drive!.value.isPlaying) {
      _play(_drive!);
    }
    _follow();
  }

  static Duration _ms(double seconds) => Duration(milliseconds: (seconds * 1000).round());

  /// The next leg there is still time to get ready for.
  int _nextLeg(double at) {
    var best = 0, soonest = double.infinity;
    for (var i = 0; i < _legs; i++) {
      final ahead = (_road(i) - _lead - at - .16) % _loop;
      if (ahead < soonest) (soonest, best) = (ahead, i);
    }
    return best;
  }

  bool get _goOn => _busy > 0 || !_wantRest;

  /// Watches the film picture by picture, only while there is something to
  /// watch for.
  void _follow() {
    if (_drive == null || _stop == null || _state == Drive.still || _off) return;
    final needed =
        _state == Drive.braking || _state == Drive.leaving || (_state == Drive.driving && _wantRest && _busy == 0);
    _ticker ??= Ticker(_look);
    if (needed && !_ticker!.isActive) {
      _seenWhen = Duration.zero;
      _seenAt = -1;
      _ticker!.start();
    }
    if (!needed && _ticker!.isActive) _ticker!.stop();
  }

  bool _looking = false;
  bool _joining = false;

  /// A film that stands still although it should be running gets started again:
  /// the phone may have stopped it without a word. If that doesn't help, the car
  /// simply counts as parked, so the next pull can set it off.
  Future<bool> _stuck(Duration now) async {
    final film = _state == Drive.driving ? _drive! : _stop!, at = await _time(film);
    if ((at - _seenAt).abs() > .001) {
      _seenAt = at;
      _seenWhen = now;
      _nudges = 0;
      return false;
    }
    if (now - _seenWhen < const Duration(milliseconds: 350)) return false;
    _seenWhen = now;
    if (_off) return true;
    if (_nudges++ < 4) {
      debugPrint('Film: stood still while ${_state.name}, starting it again');
      await film.pause();
      await film.play();
      return true;
    }
    _nudges = 0;
    if (_state == Drive.driving) return true;
    if (_state == Drive.braking) _at = (_at + 1) % _legs;
    await _stop!.pause();
    await _stop!.seekTo(_ms(_at * _leg + _still - .03));
    _showStop = true;
    _become(Drive.resting);
    return true;
  }

  Future<void> _look(Duration now) async {
    if (_looking || _joining) return;
    _looking = true;
    try {
      if (_state == Drive.braking && await _time(_stop!) >= (_at + 1) * _leg - .02) {
        // At the end of its road, where standing still is right
      } else if (await _stuck(now)) {
        return;
      }
      switch (_state) {
        case Drive.driving:
          if (!_wantRest || _busy > 0) {
            _aim = null;
            return;
          }
          final at = await _time(_drive!) % _loop;
          if (_aim == null) {
            _aim = _nextLeg(at);
            await _stop!.seekTo(_ms(_aim! * _leg + _full - _lead));
            return;
          }
          final past = (at - (_road(_aim!) - _lead) + _loop / 2) % _loop - _loop / 2;
          if (past >= -.01 && past < .1) {
            _at = _aim!;
            _aim = null;
            await _join(toStop: true);
          } else if (past >= .1 && past < 2) {
            _aim = null; // missed it, take the next one
          }
        case Drive.braking:
          final end = (_at + 1) * _leg;
          if (await _time(_stop!) >= end + (_at == _legs - 1 ? -.02 : .05)) {
            await _stop!.pause();
            _at = (_at + 1) % _legs;
            // The film stands still a little longer. Skipping that now, unseen,
            // lets the car pull away the moment somebody asks.
            await _stop!.seekTo(_ms(_at * _leg + _still - .03));
            _become(Drive.resting);
            if (_goOn) _pullAway();
          }
        case Drive.leaving:
          if (await _time(_stop!) >= _at * _leg + _full - _lead) await _join(toStop: false);
        default:
          break;
      }
    } catch (e) {
      debugPrint('Film: $e');
    } finally {
      _looking = false;
      _follow();
    }
  }

  static Future<double> _time(VideoPlayerController v) async =>
      (await v.position ?? Duration.zero).inMicroseconds / 1e6;

  /// Hands over from one shot to the other at the blink where both show the
  /// same road.
  ///
  /// The second shot starts early and out of sight. Once it runs, the two are
  /// compared and it is hurried or held for a moment until they match to within
  /// a picture. Then it waits for the right moment. Pulling away, it may turn
  /// out by then that the answer is in: the car simply brakes instead.
  Future<void> _join({required bool toStop}) async {
    _joining = true;
    final cuts = _cuts, from = toStop ? _drive! : _stop!, to = toStop ? _stop! : _drive!;
    bool interrupted() => _off || _cuts != cuts;
    // Both films were paused half way through. Forget about it and carry on
    // with the first one; the hand-over is tried again from there.
    Future<void> callOff() async {
      await to.pause();
      _aim = null;
      await _play(from);
    }

    // How far the clock of the drive is from that of the stops
    final gap = _road(_at) - (_at * _leg + _full), sign = toStop ? 1 : -1;
    try {
      await to.play();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      Future<double> off() async {
        final pair = await Future.wait([_time(from), _time(to)]);
        return (pair[0] - sign * gap - pair[1] + _loop / 2) % _loop - _loop / 2;
      }

      Future<double> spare() async => _at * _leg + _full + .03 - await _time(_stop!);
      var d = await off();
      for (var i = 0; i < 4 && d.abs() > .012 && await spare() > .16; i++) {
        if (d.abs() >= .25) {
          // Too far to catch up by hurrying: jump there
          await to.seekTo(_ms(await _time(to) + d));
          await Future<void>.delayed(const Duration(milliseconds: 40));
        } else {
          const nudge = .12;
          await to.setPlaybackSpeed((1 + d / nudge).clamp(.35, 2.0));
          await Future<void>.delayed(const Duration(milliseconds: 120));
          await to.setPlaybackSpeed(1);
        }
        if (interrupted()) return await callOff();
        d = await off();
      }
      if (toStop && d.abs() > .07) {
        // A visible jump would be worse than a second more on the road
        await to.pause();
        return;
      }
      final left = await spare();
      if (left > 0) await Future<void>.delayed(_ms(left));
      if (interrupted()) return await callOff();
      if (!toStop && !_goOn) {
        _state = Drive.braking;
        await to.pause();
        return;
      }
      _showStop = toStop;
      _state = toStop ? Drive.braking : Drive.driving;
      notifyListeners();
      debugPrint('Film: ${_state.name}, ${(d * 1000).round()} ms apart, ${(left * 1000).round()} ms to spare');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await from.pause();
    } finally {
      _joining = false;
      _seenAt = -1;
    }
  }
}

/// Shows the mountain film, as wide as the screen. [cut] is where its lower
/// edge sits, measured from the top of the screen.
class FilmStage extends StatelessWidget {
  const FilmStage({super.key, required this.cut, this.edge = 0});

  final double cut;

  /// How strongly the lower edge fades into the page, 0 to 1.
  final double edge;

  static const ratio = 2854 / 1320;

  /// The film's height on a screen of this size. It always covers the splash.
  static double heightFor(Size screen) => math.max(screen.width * ratio, screen.height);

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final h = heightFor(screen);
    final w = h / ratio;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: (screen.width - w) / 2,
          top: cut - h,
          width: w,
          height: h,
          child: const RepaintBoundary(child: _FilmPicture()),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: cut - 122,
          height: 126,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, .93],
                  colors: [const Color(0x00FFFFFF), Color.fromRGBO(255, 255, 255, edge)],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilmPicture extends StatelessWidget {
  const _FilmPicture();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: MountainFilm.instance,
    builder: (context, _) {
      final film = MountainFilm.instance;
      final still = Image.asset(
        film.state == Drive.still ? 'assets/film/rest.webp' : 'assets/film/drive.webp',
        fit: BoxFit.fill,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      );
      if (!film.ready) return SizedBox.expand(child: still);
      return Semantics(
        label: 'A car driving a snowy mountain road',
        child: Stack(
          fit: StackFit.expand,
          children: [
            still,
            VideoPlayer(film.drive!),
            if (film.stop != null) Opacity(opacity: film.showStop ? 1 : 0, child: VideoPlayer(film.stop!)),
          ],
        ),
      );
    },
  );
}

/// A short film that loops while it can be seen, with a picture before it is
/// ready and when Reduce Motion or Low Power Mode is on. With [once] it plays a
/// single time and holds its last picture, called [rest] if that differs from
/// the first.
class LoopFilm extends StatefulWidget {
  const LoopFilm(
    this.name, {
    super.key,
    required this.ratio,
    this.once = false,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.label,
    this.rest,
  });
  final String name;
  final String? rest;
  final double ratio;
  final bool once;
  final BoxFit fit;
  final Alignment alignment;
  final String? label;

  @override
  State<LoopFilm> createState() => LoopFilmState();
}

class LoopFilmState extends State<LoopFilm> with SingleTickerProviderStateMixin {
  VideoPlayerController? _v;
  bool _ready = false;
  bool _calm = false;
  bool _seen = true;

  @override
  void initState() {
    super.initState();
    PowerSaving.instance.addListener(_changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = Motion.calm(context);
    // Pauses by itself behind other screens and hidden tabs
    _seen = TickerMode.valuesOf(context).enabled;
    _changed();
  }

  bool get _still => _calm || PowerSaving.instance.value;

  void _changed() {
    if (!mounted) return;
    if (_still || !_seen) {
      _v?.pause();
      _coast?.stop();
    } else if (_v == null) {
      _open();
    } else if (_ready && !(widget.once && _v!.value.isCompleted) && !_held) {
      _v!.play();
    }
    if (_still && _ready) setState(() {});
  }

  Future<void> _open() async {
    final v = _v = VideoPlayerController.asset(
      'assets/film/${widget.name}.mp4',
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    try {
      await v.initialize();
      await v.setVolume(0);
      await v.setLooping(!widget.once);
      if (!mounted) return;
      if (_seen && !_still) await v.play();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      debugPrint('Film ${widget.name}: $e');
    }
  }

  /// Plays it once more from the start.
  void again() {
    if (!_ready || _still) return;
    _held = false;
    _coast?.stop();
    _v!.seekTo(Duration.zero).then((_) => mounted ? _v!.play() : null);
  }

  // ── Turning it by hand ─────────────────────────────────────────────────────
  Ticker? _coast;
  bool _held = false, _seeking = false;
  double _turn = 0, _shown = -1, _speed = 0;
  Duration _last = Duration.zero;

  /// A finger takes hold of the vehicle.
  Future<void> grab() async {
    if (!_ready || _still) return;
    _coast?.stop();
    _held = true;
    await _v!.pause();
    final at = await _v!.position ?? Duration.zero;
    _turn = _Spin.turnAt(at.inMicroseconds / 1e6);
  }

  /// Turns it by a part of a full turn.
  void turn(double by) {
    if (!_held) return;
    _turn += by;
    _seek();
  }

  /// Lets go: it keeps turning for a moment, slower and slower.
  void letGo(double speed) {
    if (!_held) return;
    _speed = speed.clamp(-2.5, 2.5);
    _last = Duration.zero;
    _coast ??= createTicker((now) {
      final dt = (now - _last).inMicroseconds / 1e6;
      _last = now;
      _speed *= math.exp(-3.2 * dt);
      turn(_speed * dt);
      if (_speed.abs() < .012) _coast!.stop();
    });
    _coast!
      ..stop()
      ..start();
  }

  /// One jump at a time, always to where the vehicle should be by then.
  Future<void> _seek() async {
    if (_seeking) return;
    _seeking = true;
    while (mounted && _shown != _turn) {
      _shown = _turn;
      await _v!.seekTo(Duration(microseconds: (_Spin.timeAt(_turn) * 1e6).round()));
    }
    _seeking = false;
  }

  @override
  void dispose() {
    PowerSaving.instance.removeListener(_changed);
    _coast?.dispose();
    _v?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    image: widget.label != null,
    child: ClipRect(
      child: FittedBox(
        fit: widget.fit,
        alignment: widget.alignment,
        child: SizedBox(
          width: 1000,
          height: 1000 / widget.ratio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/film/${_still ? widget.rest ?? widget.name : widget.name}.webp',
                fit: BoxFit.fill,
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
              if (_ready && !_still) VideoPlayer(_v!),
            ],
          ),
        ),
      ),
    ),
  );
}

/// How far the vehicle has turned at each moment of its film. The film starts
/// and ends gently, so the turn doesn't run evenly with the clock.
abstract final class _Spin {
  static const _soft = .9; // seconds to reach full speed, and to stop
  static const _length = 6.0333;
  static const _full = _length - _soft; // seconds at full speed that make one turn

  /// Part of a turn, 0 to 1, after [t] seconds.
  static double turnAt(double t) {
    if (t < _soft) return t * t / (2 * _soft) / _full;
    final left = _length - t;
    if (left < _soft) return 1 - left * left / (2 * _soft) / _full;
    return (t - _soft / 2) / _full;
  }

  /// The moment that shows [turn], which may be any number of turns.
  static double timeAt(double turn) {
    final part = (turn % 1) * _full, last = _full - part;
    if (part < _soft / 2) return math.sqrt(2 * _soft * part);
    if (last < _soft / 2) return _length - math.sqrt(2 * _soft * last) - .001;
    return part + _soft / 2;
  }
}
