import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';
import 'motion.dart';

/// What the car on the mountain road is doing.
enum Drive { loading, driving, braking, resting, leaving, still }

/// The mountain drive behind the splash, log in, sign up and home.
///
/// One film for all of them, so moving between those screens never cuts.
/// It is made of two shots:
///  * the drive, eight seconds that repeat without a seam
///  * the stop: the car brakes, stands still, and pulls away again
///
/// The stop was filmed as real slowing down, sixty pictures a second with the
/// blur fading out, so the car looks sharp when it comes to rest. Both shots
/// share half a second of the same road at each end. That is where one takes
/// over from the other.
class MountainFilm extends ChangeNotifier with WidgetsBindingObserver {
  MountainFilm._() {
    WidgetsBinding.instance.addObserver(this);
  }

  static final MountainFilm instance = MountainFilm._();

  static const _loop = 8.0; // seconds in one round of the drive
  static const _brakeAt = 4.7; // where in the round the stop can take over
  static const _stand = 2.35; // the stop: the car stands still from here
  static const _away = 4.2; // the stop: back at full speed from here
  static const _joinAt = 6.8; // the matching place in the round

  VideoPlayerController? _drive;
  VideoPlayerController? _stop;
  Drive _state = Drive.loading;
  Drive get state => _state;

  bool _showStop = false;
  bool _wantRest = false;
  int _busy = 0;
  bool _hidden = false;
  bool _asleep = false;
  bool _calm = false;
  Future<void>? _loading;
  Ticker? _ticker;

  bool get ready => _drive != null && _state != Drive.still && _state != Drive.loading;
  VideoPlayerController? get drive => _drive;
  VideoPlayerController? get stop => _stop;
  bool get showStop => _showStop;

  /// Loads both shots. Safe to call again and again.
  Future<void> load({bool calm = false}) => _loading ??= _load(calm);

  Future<void> _load(bool calm) async {
    _calm = calm;
    if (calm) return _become(Drive.still);
    final options = VideoPlayerOptions(mixWithOthers: true); // never stops someone's music
    try {
      final drive = VideoPlayerController.asset('assets/film/drive.mp4', videoPlayerOptions: options);
      final stop = VideoPlayerController.asset('assets/film/pause.mp4', videoPlayerOptions: options);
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

  void _become(Drive next) {
    if (_state == next) return;
    _state = next;
    notifyListeners();
  }

  Future<void> _play(VideoPlayerController v) async {
    if (!_hidden && !_asleep) await v.play();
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final asleep = state != AppLifecycleState.resumed && state != AppLifecycleState.inactive;
    if (asleep == _asleep) return;
    _asleep = asleep;
    _wakeOrSleep();
  }

  void _wakeOrSleep() {
    if (_calm || _drive == null) return;
    if (_hidden || _asleep) {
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
    }
    _follow();
  }

  /// Watches the film picture by picture, only while there is something to
  /// watch for.
  void _follow() {
    if (_calm || _drive == null || _stop == null || _hidden || _asleep) return;
    final needed =
        _state == Drive.braking || _state == Drive.leaving || (_state == Drive.driving && _wantRest && _busy == 0);
    _ticker ??= Ticker((_) => _look());
    if (needed && !_ticker!.isActive) _ticker!.start();
    if (!needed && _ticker!.isActive) _ticker!.stop();
  }

  bool _looking = false;
  bool _joining = false;

  Future<void> _look() async {
    if (_looking || _joining) return;
    _looking = true;
    try {
      switch (_state) {
        case Drive.driving:
          final at = await _at(_drive!) % _loop;
          if (_wantRest && _busy == 0 && at >= _brakeAt - .05 && at < _brakeAt + .12) {
            await _join(from: _drive!, to: _stop!, gap: _brakeAt, showStop: true, next: Drive.braking);
          }
        case Drive.braking:
          if (await _at(_stop!) >= _stand) {
            await _stop!.pause();
            _become(Drive.resting);
            if (_busy > 0 || !_wantRest) _pullAway();
          }
        case Drive.leaving:
          final at = await _at(_stop!);
          if (at >= _away - .05) {
            await _join(from: _stop!, to: _drive!, gap: _away - _joinAt, showStop: false, next: Drive.driving);
            unawaited(_stop!.seekTo(Duration.zero));
          }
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

  static Future<double> _at(VideoPlayerController v) async => (await v.position ?? Duration.zero).inMicroseconds / 1e6;

  /// Hands over from one shot to the other while both show the same road.
  ///
  /// The second shot starts out of sight. Once it runs, the two are compared
  /// and it is hurried or held for a moment until they match to within a
  /// picture. Only then is it shown.
  Future<void> _join({
    required VideoPlayerController from,
    required VideoPlayerController to,
    required double gap,
    required bool showStop,
    required Drive next,
  }) async {
    _joining = true;
    try {
      final clock = Stopwatch()..start();
      await to.play();
      await Future<void>.delayed(const Duration(milliseconds: 90));
      Future<double> off() async {
        final pair = await Future.wait([_at(from), _at(to)]);
        var d = (pair[0] - gap) - pair[1];
        if (from == _drive) d = (d + _loop / 2) % _loop - _loop / 2;
        return d;
      }

      var d = await off();
      if (d.abs() > .012 && d.abs() < .3) {
        const nudge = .16;
        await to.setPlaybackSpeed((1 + d / nudge).clamp(.35, 2.0));
        await Future<void>.delayed(const Duration(milliseconds: 160));
        await to.setPlaybackSpeed(1);
        d = await off();
      }
      _showStop = showStop;
      _state = next;
      notifyListeners();
      debugPrint('Film: joined ${next.name}, ${(d * 1000).round()} ms apart, took ${clock.elapsedMilliseconds} ms');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await from.pause();
      if (showStop) {
        // Wait at the place where the drive will pick up again
        final round = ((await _at(from)) / _loop).floor();
        final room = (from.value.duration.inSeconds / _loop).floor() - 2;
        await from.seekTo(Duration(milliseconds: (((round < room ? round : 0) * _loop + _joinAt) * 1000).round()));
      }
    } finally {
      _joining = false;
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
/// ready and when Reduce Motion is on. With [once] it plays a single time.
class LoopFilm extends StatefulWidget {
  const LoopFilm(
    this.name, {
    super.key,
    required this.ratio,
    this.once = false,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.label,
  });
  final String name;
  final double ratio;
  final bool once;
  final BoxFit fit;
  final Alignment alignment;
  final String? label;

  @override
  State<LoopFilm> createState() => LoopFilmState();
}

class LoopFilmState extends State<LoopFilm> {
  VideoPlayerController? _v;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_v == null && !Motion.calm(context)) _open();
    // Pauses by itself behind other screens and hidden tabs
    final seen = TickerMode.valuesOf(context).enabled;
    if (_ready) seen ? _resume() : _v!.pause();
  }

  void _resume() {
    if (widget.once && _v!.value.isCompleted) return;
    _v!.play();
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
      if (TickerMode.valuesOf(context).enabled) await v.play();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      debugPrint('Film ${widget.name}: $e');
    }
  }

  /// Plays it once more from the start.
  void again() {
    if (!_ready) return;
    _v!.seekTo(Duration.zero).then((_) => mounted ? _v!.play() : null);
  }

  @override
  void dispose() {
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
                'assets/film/${widget.name}.webp',
                fit: BoxFit.fill,
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
              if (_ready) VideoPlayer(_v!),
            ],
          ),
        ),
      ),
    ),
  );
}
