import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'motion.dart';
import 'press.dart';
import 'road_map.dart';
import 'tokens.dart';

/// The map under everything: pale land and white roads, so the route and the
/// cars stand out. If the road data can't be reached, plain OpenStreetMap
/// pictures in greys take its place.
class MapTiles extends StatefulWidget {
  const MapTiles({super.key, this.names = true});

  /// Shown until the map arrives.
  static const blank = Color(0xFFEFEFEF);

  /// Whether places and streets are named.
  final bool names;

  @override
  State<MapTiles> createState() => _MapTilesState();
}

class _MapTilesState extends State<MapTiles> {
  late final Future<bool> _open = RoadData.instance.open();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _open,
    builder: (context, ready) => switch (ready.data) {
      true => RoadMap(names: widget.names),
      false => const _GreyPictures(),
      null => const SizedBox.shrink(),
    },
  );
}

class _GreyPictures extends StatelessWidget {
  const _GreyPictures();

  // Mostly grey, a little lighter, with a trace of green left in the parks
  static const _s = .1, _k = .78, _b = 55.0;
  static const _r = .2126 * (1 - _s), _g = .7152 * (1 - _s), _bl = .0722 * (1 - _s);
  static const grey = ColorFilter.matrix(<double>[
    (_r + _s) * _k, _g * _k, _bl * _k, 0, _b, //
    _r * _k, (_g + _s) * _k, _bl * _k, 0, _b, //
    _r * _k, _g * _k, (_bl + _s) * _k, 0, _b, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: grey,
    child: TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      maxNativeZoom: 19,
      maxZoom: 20,
      retinaMode: RetinaMode.isHighDensity(context),
      userAgentPackageName: 'Ridify (ridify.onrender.com)',
      tileDisplay: const TileDisplay.fadeIn(duration: Duration(milliseconds: 180)),
    ),
  );
}

/// The people behind the map ask for this to be readable on every map.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    label: '© OpenMapTiles, © OpenStreetMap contributors',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: const Color(0xD9FFFFFF), borderRadius: BorderRadius.circular(7)),
          child: Text(
            '© OpenMapTiles © OpenStreetMap',
            style: T.of(10.5, 600, color: context.c.sub, height: 1.2),
          ),
        ),
      ),
    ),
  );
}

/// Light behind the clock, so it can be read over any map.
class MapVeil extends StatelessWidget {
  const MapVeil({super.key});

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    top: 0,
    height: MediaQuery.paddingOf(context).top + 26,
    child: const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [.45, 1],
            colors: [Color(0xEBFFFFFF), Color(0x00FFFFFF)],
          ),
        ),
      ),
    ),
  );
}

/// Moves a map the way a hand would, instead of jumping. A finger on the map
/// always wins.
mixin MapGlide<W extends StatefulWidget> on State<W>, TickerProviderStateMixin<W> {
  final map = MapController();
  late final AnimationController _glide;
  LatLng? _c0, _c1;
  double _z0 = 0, _z1 = 0, _r0 = 0, _r1 = 0;

  @override
  void initState() {
    super.initState();
    _glide = AnimationController(vsync: this)..addListener(_step);
  }

  void _step() {
    final t = Motion.sheet.transform(_glide.value), a = _c0!, b = _c1!;
    map.moveAndRotate(
      LatLng(a.latitude + (b.latitude - a.latitude) * t, a.longitude + (b.longitude - a.longitude) * t),
      _z0 + (_z1 - _z0) * t,
      _r0 + (_r1 - _r0) * t,
    );
  }

  void stopGlide() => _glide.stop();

  void glideTo(LatLng center, {double? zoom, double? rotation, Duration duration = const Duration(milliseconds: 700)}) {
    if (!mounted) return;
    final MapCamera cam;
    try {
      cam = map.camera;
    } catch (_) {
      return; // not on screen yet
    }
    _c0 = cam.center;
    _c1 = center;
    _z0 = cam.zoom;
    _z1 = zoom ?? cam.zoom;
    _r0 = (cam.rotation + 180) % 360 - 180;
    _r1 = rotation ?? _r0;
    _glide.duration = Motion.calm(context) ? const Duration(milliseconds: 1) : duration;
    _glide.forward(from: 0);
  }

  void glideFit(List<LatLng> points, {EdgeInsets padding = const EdgeInsets.all(70), double maxZoom = 16}) {
    if (!mounted || points.isEmpty) return;
    try {
      final to = CameraFit.coordinates(coordinates: points, padding: padding, maxZoom: maxZoom).fit(map.camera);
      glideTo(to.center, zoom: to.zoom);
    } catch (_) {
      glideTo(points.first, zoom: 15);
    }
  }

  void faceNorth() {
    try {
      glideTo(map.camera.center, rotation: 0, duration: Motion.base);
    } catch (_) {}
  }

  @override
  void dispose() {
    _glide.dispose();
    map.dispose();
    super.dispose();
  }
}

/// Where a car is and where it points, sliding smoothly between the positions
/// that arrive every few seconds.
class CarTrack extends ChangeNotifier {
  CarTrack(TickerProvider vsync) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  LatLng? _from, _to, at;
  double _h0 = 90, _h1 = 90, heading = 90;
  Duration _time = const Duration(milliseconds: 900);
  DateTime? _last;

  static const _distance = Distance();

  /// Until it has driven somewhere, nobody knows which way it points.
  bool _drove = false;

  /// A parked car faces the road it is about to take.
  void face(List<LatLng> road) {
    final here = at;
    if (_drove || here == null) return;
    for (final p in road) {
      if (_distance(here, p) < 20) continue;
      heading = _bearing(here, p);
      return notifyListeners();
    }
  }

  void moveTo(LatLng next, {bool calm = false}) {
    final now = DateTime.now();
    final here = at;
    if (here == null || calm || _distance(here, next) > 1500) {
      _ticker.stop();
      if (here != null && _distance(here, next) > 4) {
        heading = _bearing(here, next);
        _drove = true;
      }
      at = next;
      _last = now;
      return notifyListeners();
    }
    if (_distance(here, next) < 1) return;
    _from = here;
    _to = next;
    _h0 = heading;
    if (_distance(here, next) > 6) _drove = true;
    // Tiny moves are mostly GPS noise and must not spin the car
    _h1 = _distance(here, next) > 6 ? heading + _shortest(heading, _bearing(here, next)) : heading;
    // Arrive about when the next position is due, so it never stops and starts
    final gap = _last == null ? 900 : now.difference(_last!).inMilliseconds;
    _time = Duration(milliseconds: gap.clamp(500, 2600));
    _last = now;
    _ticker.stop();
    _ticker.start();
  }

  void _tick(Duration t) {
    final k = (t.inMicroseconds / _time.inMicroseconds).clamp(0.0, 1.0);
    final a = _from!, b = _to!;
    at = LatLng(a.latitude + (b.latitude - a.latitude) * k, a.longitude + (b.longitude - a.longitude) * k);
    heading = _h0 + (_h1 - _h0) * Curves.easeOut.transform((k * 2.2).clamp(0, 1));
    if (k >= 1) _ticker.stop();
    notifyListeners();
  }

  static double _shortest(double a, double b) => ((b - a) % 360 + 540) % 360 - 180;
  static double _bearing(LatLng a, LatLng b) => (_distance.bearing(a, b) + 360) % 360;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

/// The road still ahead of the car.
///
/// Only speaks up when the car passes a bend, so the long line isn't drawn
/// again for every step the car takes.
class RoadAhead extends ChangeNotifier {
  List<LatLng> _road = const [];
  int _next = 0;

  /// From the next bend to the end.
  List<LatLng> rest = const [];

  bool get isEmpty => _road.isEmpty;

  void show(List<LatLng> road, LatLng? car) {
    _road = road;
    _next = 0;
    rest = road;
    if (car != null) follow(car);
    notifyListeners();
  }

  /// False when the car has left this road.
  bool follow(LatLng car) {
    if (_road.length < 2) return true;
    final k = math.cos(car.latitude * math.pi / 180) * 111320;
    var best = double.infinity, at = 0;
    // Mostly the car is where it just was; look everywhere only if it isn't
    for (final (a, b) in [(math.max(0, _next - 2), math.min(_road.length - 1, _next + 12)), (0, _road.length - 1)]) {
      for (var i = a; i < b; i++) {
        final ax = (_road[i].longitude - car.longitude) * k, ay = (_road[i].latitude - car.latitude) * 110540;
        final dx = (_road[i + 1].longitude - _road[i].longitude) * k,
            dy = (_road[i + 1].latitude - _road[i].latitude) * 110540;
        final len = dx * dx + dy * dy, t = len == 0 ? 0.0 : (-(ax * dx + ay * dy) / len).clamp(0.0, 1.0);
        final x = ax + dx * t, y = ay + dy * t, d = x * x + y * y;
        if (d < best) (best, at) = (d, i);
      }
      if (best < 45 * 45) break;
    }
    if (best > 130 * 130) return false;
    if (at + 1 != _next) {
      _next = at + 1;
      rest = _road.sublist(_next);
      notifyListeners();
    }
    return true;
  }
}

/// The car from above, pointing the way it drives.
Marker carMarker(LatLng at, double heading, {double length = 54}) => Marker(
  point: at,
  width: length,
  height: length,
  child: Transform.rotate(
    angle: (heading - 90) * math.pi / 180,
    child: Semantics(
      label: 'Car',
      image: true,
      child: Image.asset('assets/cars/top.webp', filterQuality: FilterQuality.medium),
    ),
  ),
);

/// The way ahead, black with a white edge.
Polyline<Object> roadLine(List<LatLng> points, {Color color = const Color(0xFF000000), double width = 5}) => Polyline(
  points: points,
  color: color,
  strokeWidth: width,
  borderColor: const Color(0xFFFFFFFF),
  borderStrokeWidth: 2.5,
  strokeJoin: StrokeJoin.round,
);

/// Start: a ring. End: a square. The same signs as in every trip line.
Marker spotMarker(LatLng at, {required bool start}) => Marker(
  point: at,
  width: 24,
  height: 24,
  child: CustomPaint(painter: SpotPainter(start)),
);

class SpotPainter extends CustomPainter {
  const SpotPainter(this.start);
  final bool start;

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero);
    final white = Paint()..color = const Color(0xFFFFFFFF), ink = Paint()..color = const Color(0xFF000000);
    RRect box(double s, double r) =>
        RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: s, height: s), Radius.circular(r));
    canvas.drawRRect(box(23, start ? 12 : 8), white);
    canvas.drawRRect(box(19, start ? 10 : 6), ink);
    canvas.drawRRect(box(9, start ? 5 : 2.5), white);
  }

  @override
  bool shouldRepaint(SpotPainter old) => old.start != start;
}

/// A person's stop: their letter in a circle, or "You". [name] is read aloud.
class PersonPin extends StatelessWidget {
  const PersonPin(this.text, {super.key, required this.name, this.dark = true, this.now = true});
  final String text, name;

  /// Black to get in, white to get out.
  final bool dark;

  /// The stop that comes next has a wide soft ring around it.
  final bool now;

  static const size = 92.0;

  @override
  Widget build(BuildContext context) {
    final fill = dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
        ink = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: now ? const Color(0x12000000) : null),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: dark ? Colors.white : Colors.black, width: 3),
            boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 8, offset: Offset(0, 2))],
          ),
          child: Text(
            text,
            textScaler: TextScaler.noScaling,
            style: T.of(text.length > 1 ? 12 : 15, 750, color: ink, height: 1),
          ),
        ),
      ),
    );
  }
}

Marker personMarker(LatLng at, String text, {required String name, bool dark = true, bool now = true}) => Marker(
  point: at,
  width: PersonPin.size,
  height: PersonPin.size,
  child: PersonPin(text, name: name, dark: dark, now: now),
);

/// A person waiting, as a dot that breathes.
class PersonDot extends StatefulWidget {
  const PersonDot({super.key});
  @override
  State<PersonDot> createState() => _PersonDotState();
}

class _PersonDotState extends State<PersonDot> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Motion.calm(context) ? _run.stop() : _run.repeat();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DotPainter(_run), size: const Size.square(56));
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero), k = Curves.easeOut.transform(t.value);
    canvas.drawCircle(o, 9 + 19 * k, Paint()..color = Color.fromRGBO(0, 0, 0, .16 * (1 - k)));
    canvas.drawCircle(o, 10, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(o, 7, Paint()..color = const Color(0xFF000000));
  }

  @override
  bool shouldRepaint(_DotPainter old) => false;
}

/// Shows only while the map is turned; brings north back up.
class NorthButton extends StatelessWidget {
  const NorthButton({super.key, required this.map, required this.onTap, required this.icon});
  final MapController map;
  final VoidCallback onTap;
  final Widget icon;

  @override
  Widget build(BuildContext context) => StreamBuilder<MapEvent>(
    stream: map.mapEventStream,
    builder: (context, _) {
      var turn = 0.0;
      try {
        turn = (map.camera.rotation + 180) % 360 - 180;
      } catch (_) {}
      final on = turn.abs() > 1;
      return IgnorePointer(
        ignoring: !on,
        child: AnimatedOpacity(
          opacity: on ? 1 : 0,
          duration: Motion.fast,
          child: AnimatedScale(
            scale: on ? 1 : .9,
            duration: Motion.fast,
            curve: Motion.out,
            child: Pressable(
              onTap: onTap,
              label: 'Turn the map north up',
              radius: 24,
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x2E000000), blurRadius: 12, offset: Offset(0, 3))],
                ),
                child: Transform.rotate(angle: turn * math.pi / 180, child: icon),
              ),
            ),
          ),
        ),
      );
    },
  );
}
