import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridify/ui/film.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// Plays films by the test's own clock, and can be stopped the way a phone does.
class _Player extends VideoPlayerPlatform {
  _Player(this.now);
  DateTime Function() now;

  /// Every test has a clock of its own.
  void use(DateTime Function() clock) {
    for (final id in _at.keys) {
      _hold(id);
    }
    now = clock;
  }

  final _at = <int, Duration>{};
  final _since = <int, DateTime>{};
  final _speed = <int, double>{};
  final _length = <int, Duration>{};

  bool playing(int id) => _since.containsKey(id);
  void _hold(int id) {
    final at = _where(id);
    _since.remove(id);
    _at[id] = at;
  }

  Duration _where(int id) {
    final s = _since[id];
    final at = _at[id]! + (s == null ? Duration.zero : now().difference(s) * _speed[id]!);
    return at < _length[id]!
        ? at
        : (id == 0 ? Duration(microseconds: at.inMicroseconds % _length[id]!.inMicroseconds) : _length[id]!);
  }

  Duration where(int id) => _where(id);

  /// How long a jump takes, as on a real phone.
  Duration slow = Duration.zero;

  /// The system stops the film and tells nobody.
  void stall(int id) => _hold(id);

  @override
  Future<void> init() async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = _at.length;
    _at[id] = Duration.zero;
    _speed[id] = 1;
    _length[id] = options.dataSource.asset!.contains('drive')
        ? const Duration(milliseconds: 8000)
        : const Duration(milliseconds: 16800);
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int id) => Stream.value(
    VideoEvent(eventType: VideoEventType.initialized, duration: _length[id], size: const Size(1320, 2854)),
  );
  @override
  Future<void> play(int id) async {
    if (slow > Duration.zero) await Future<void>.delayed(slow ~/ 2);
    _since[id] ??= now();
  }

  @override
  Future<void> pause(int id) async => _hold(id);
  @override
  Future<void> seekTo(int id, Duration to) async {
    if (slow > Duration.zero) await Future<void>.delayed(slow);
    _at[id] = to;
    if (playing(id)) _since[id] = now();
  }

  @override
  Future<Duration> getPosition(int id) async => _where(id);
  @override
  Future<void> setPlaybackSpeed(int id, double speed) async {
    final on = playing(id);
    _hold(id);
    _speed[id] = speed;
    if (on) _since[id] = now();
  }

  @override
  Future<void> setLooping(int id, bool looping) async {}
  @override
  Future<void> setVolume(int id, double volume) async {}
  @override
  Future<void> setMixWithOthers(bool mix) async {}
  @override
  Future<void> dispose(int id) async {}
  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox();
}

void main() {
  testWidgets('whatever interrupts it, the car stops and drives again on the next pull', (tester) async {
    final player = _Player(tester.binding.clock.now);
    VideoPlayerPlatform.instance = player;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('ridify/power'),
      (_) async => false,
    );
    final film = MountainFilm.instance;
    Future<void> run(int ms) async {
      for (var i = 0; i < ms; i += 16) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    Future<bool> until(bool Function() yes, [int ms = 6000]) async {
      for (var i = 0; i < ms && !yes(); i += 16) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      return yes();
    }

    await tester.pumpWidget(const SizedBox());
    unawaited(film.load());
    await run(300);
    expect(film.state, Drive.driving);

    Future<void> pull() async {
      unawaited(film.during(Future<void>.delayed(const Duration(milliseconds: 400))));
      expect(await until(() => player.playing(1), 300), isTrue, reason: 'the car pulls away');
      expect(await until(() => film.state == Drive.resting), isTrue, reason: 'and stops again');
    }

    // Covered for a blink in every phase of slowing down
    film.rest();
    for (var wait = 0; wait <= 1600; wait += 80) {
      expect(await until(() => player.playing(1)), isTrue);
      await run(wait);
      film.covered = true;
      await run(48);
      film.covered = false;
      expect(await until(() => film.state == Drive.resting), isTrue, reason: 'covered $wait ms into the stop');
      film.roll();
      expect(await until(() => film.state == Drive.driving), isTrue);
      film.rest();
    }
    expect(await until(() => film.state == Drive.resting), isTrue);
    await pull();

    // The phone stops the film by itself, while pulling away and while braking
    for (final wait in [200, 1200]) {
      unawaited(film.during(Future<void>.delayed(const Duration(milliseconds: 400))));
      await run(wait);
      player.stall(1);
      expect(await until(() => film.state == Drive.resting, 9000), isTrue, reason: 'stalled after $wait ms');
      await pull();
    }
    film.covered = true;
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hammering refresh never makes the picture jump', (tester) async {
    final player = VideoPlayerPlatform.instance as _Player
      ..use(tester.binding.clock.now)
      ..slow = const Duration(milliseconds: 90);
    final film = MountainFilm.instance;
    await tester.pumpWidget(const SizedBox());
    film.covered = false;
    film.rest();
    final dice = math.Random(7);
    final jumps = <String>[];
    // A needless restart is a stutter
    var restarts = 0;
    final said = debugPrint;
    debugPrint = (m, {wrapWidth}) => (m ?? '').contains('stood still') ? restarts++ : null;
    double at(int id) => player.where(id).inMicroseconds / 1e6;
    var was = film.showStop, seen = at(was ? 1 : 0), next = 0, wasState = film.state;
    // Where the drive is at the blink the two films show the same road
    double road(double stop) => ((stop / 2.1).floor() + .55 + (stop % 2.1 - 1.1)) % 8;
    for (var t = 0; t < 90000; t += 16) {
      if (t >= next) {
        unawaited(film.during(Future<void>.delayed(Duration(milliseconds: 80 + dice.nextInt(900)))));
        next = t + 60 + dice.nextInt(t % 20000 < 12000 ? 500 : 2600);
      }
      await tester.pump(const Duration(milliseconds: 16));
      final now = film.showStop, p = at(now ? 1 : 0);
      if (now == was) {
        var step = p - seen;
        if (!now) step = (step + 4) % 8 - 4;
        // Standing still, one leg may give way to the next: the same picture
        final parked = now && (seen % 2.1 > 1.95 || seen % 2.1 < .25) && (p % 2.1 < .25 || p % 2.1 > 1.95);
        if ((step < -.02 || step > .08) && !parked) jumps.add('$t ms ${wasState.name}>${film.state.name}: $seen > $p');
      } else {
        final d = ((now ? road(p) - seen : p - road(seen)) + 4) % 8 - 4;
        if (d.abs() > .09) jumps.add('$t ms switch to ${film.state.name}: ${d.toStringAsFixed(2)} s');
      }
      was = now;
      seen = p;
      wasState = film.state;
    }
    debugPrint = said;
    debugPrint('JUMPS ${jumps.length} RESTARTS $restarts: ${jumps.take(14).join(' | ')}');
    expect(jumps, isEmpty);
    expect(restarts, 0, reason: 'nothing was wrong with the film');
    for (var t = 0; t < 8000 && film.state != Drive.resting; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(film.state, Drive.resting);
    film.covered = true;
    await tester.pump(const Duration(seconds: 2));
  });
}
