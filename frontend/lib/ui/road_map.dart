import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'map_store_io.dart' if (dart.library.js_interop) 'map_store_web.dart';
import 'tokens.dart';

// Ridify draws its own map: pale land, white roads, a few place names.
//
// The roads come from OpenStreetMap as plain shapes (openfreemap.org, free and
// without a key), not as pictures. The phone paints them, so they are sharp on
// every screen and carry only what helps on a ride.

/// What one piece of map data holds, as shapes in its own units.
class _Shapes {
  _Shapes(this.extent, this.areas, this.roads, this.names);
  final double extent;
  final List<Path> areas; // parks, water, runways
  final List<List<_Line>> roads; // by importance, small to large
  final List<_Name> names;
}

/// One stretch of road and the box it fits in.
class _Line {
  _Line(this.p) : box = _around(p);
  final Float32List p;
  final Rect box;

  static Rect _around(Float32List p) {
    var l = p[0], r = p[0], t = p[1], b = p[1];
    for (var i = 2; i + 1 < p.length; i += 2) {
      l = math.min(l, p[i]);
      r = math.max(r, p[i]);
      t = math.min(t, p[i + 1]);
      b = math.max(b, p[i + 1]);
    }
    return Rect.fromLTRB(l, t, r, b);
  }

  void addTo(Path path) {
    path.moveTo(p[0], p[1]);
    for (var i = 2; i + 1 < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
  }
}

class _Name {
  _Name(this.text, this.x, this.y, this.rank, this.from, this.angle);
  final String text;

  /// Where on the whole world map, 0 to 1.
  final double x, y;

  /// Lower comes first when two names want the same spot.
  final double rank;

  /// The zoom from which it shows.
  final double from;

  /// Streets are written along the street.
  final double angle;
}

/// Raw shapes on their way back from the other thread.
typedef _Raw = ({
  double extent,
  List<Float32List> lines,
  List<int> kinds,
  List<(String, double, double, double, double, double)> names,
});

/// Undoes how the format stores negative numbers. Written without ^, which in a
/// browser never gives a negative number.
int _signed(int n) => n.isEven ? n ~/ 2 : -((n + 1) ~/ 2);

const _park = 0, _water = 1, _runway = 2, _firstRoad = 3, _roadKinds = 6;

/// Reads the compact format the map data comes in (a Mapbox vector tile).
class _Reader {
  _Reader(this.b, [this.i = 0, int? end]) : end = end ?? b.length;
  final Uint8List b;
  int i;
  final int end;

  bool get more => i < end;

  int number() {
    var r = 0, s = 0;
    while (true) {
      final c = b[i++];
      r |= (c & 127) << s;
      if (c < 128) return r;
      s += 7;
    }
  }

  _Reader part() {
    final n = number(), from = i;
    i += n;
    return _Reader(b, from, i);
  }

  String text() => utf8.decode(Uint8List.sublistView(b, i, end), allowMalformed: true);

  void skip(int wire) {
    switch (wire) {
      case 0:
        number();
      case 1:
        i += 8;
      case 2:
        final n = number();
        i += n;
      default:
        i += 4;
    }
  }
}

@visibleForTesting
({
  double extent,
  List<Float32List> lines,
  List<int> kinds,
  List<(String, double, double, double, double, double)> names,
})
readMapPiece(Uint8List bytes, int z, int x, int y) => _read(bytes, z, x, y);

_Raw _readPiece((Uint8List, int, int, int) p) => _read(p.$1, p.$2, p.$3, p.$4);

_Raw _read(Uint8List bytes, int z, int x, int y) {
  final data = bytes.length > 2 && bytes[0] == 0x1f && bytes[1] == 0x8b ? MapStore.unzip(bytes) : bytes;
  final lines = <Float32List>[], kinds = <int>[], names = <(String, double, double, double, double, double)>[];
  final seen = <String>{};
  var size = 4096.0;
  final world = 1 << z;
  final file = _Reader(data);
  while (file.more) {
    final tag = file.number();
    if (tag >> 3 != 3) {
      file.skip(tag & 7);
      continue;
    }
    final layer = file.part();
    var name = '', extent = 4096;
    final keys = <String>[], values = <Object?>[], features = <_Reader>[];
    while (layer.more) {
      final t = layer.number();
      switch (t >> 3) {
        case 1:
          name = layer.part().text();
        case 2:
          features.add(layer.part());
        case 3:
          keys.add(layer.part().text());
        case 4:
          final v = layer.part(), k = v.number();
          values.add(switch (k >> 3) {
            1 => v.part().text(),
            4 || 5 => v.number(),
            6 => (() {
              final n = v.number();
              return _signed(n);
            })(),
            7 => v.number() == 1,
            _ => null,
          });
        case 5:
          extent = layer.number();
        default:
          layer.skip(t & 7);
      }
    }
    const used = {
      'park',
      'landcover',
      'water',
      'waterway',
      'aeroway',
      'transportation',
      'transportation_name',
      'place',
    };
    if (!used.contains(name)) continue;
    size = extent.toDouble();
    for (final f in features) {
      final about = <String, Object?>{};
      _Reader? shape;
      var type = 0;
      while (f.more) {
        final t = f.number();
        switch (t >> 3) {
          case 2:
            final tags = f.part();
            while (tags.more) {
              final k = tags.number(), v = tags.number();
              about[keys[k]] = values[v];
            }
          case 3:
            type = f.number();
          case 4:
            shape = f.part();
          default:
            f.skip(t & 7);
        }
      }
      if (shape == null) continue;
      final kind = about['class'] as String? ?? '';
      final int? into = switch (name) {
        'park' => type == 3 ? _park : null,
        'landcover' => type == 3 && (kind == 'grass' || kind == 'wood') ? _park : null,
        'water' => type == 3 && kind != 'swimming_pool' ? _water : null,
        'aeroway' => type == 3 && kind != 'aerodrome' ? _runway : null,
        'transportation' when type == 2 => switch (kind) {
          'motorway' || 'trunk' => about['ramp'] == 1 ? _firstRoad + 2 : _firstRoad + 5,
          'primary' => _firstRoad + 4,
          'secondary' => _firstRoad + 3,
          'tertiary' => _firstRoad + 2,
          // Too thin to see from this far away
          'minor' => z < 12 ? null : _firstRoad + 1,
          'service' => z < 13 ? null : _firstRoad,
          _ => null,
        },
        _ => null,
      };
      final label = name == 'place' || name == 'transportation_name';
      if (into == null && !label) continue;

      // The path: move, draw to, close
      var px = 0, py = 0;
      var points = <double>[];
      final found = <List<double>>[];
      while (shape.more) {
        final c = shape.number(), what = c & 7;
        for (var n = c >> 3; n > 0; n--) {
          if (what == 7) {
            points.addAll([points[0], points[1]]);
            continue;
          }
          final a = shape.number(), b = shape.number();
          px += _signed(a);
          py += _signed(b);
          if (what == 1 && points.isNotEmpty) {
            found.add(points);
            points = <double>[];
          }
          points.add(px.toDouble());
          points.add(py.toDouble());
        }
      }
      if (points.isNotEmpty) found.add(points);
      if (into != null) {
        for (final p in found) {
          // Bends smaller than half a point on screen only cost time
          final kept = <double>[p[0], p[1]];
          for (var i = 2; i + 1 < p.length; i += 2) {
            final end = i + 3 >= p.length, dx = p[i] - kept[kept.length - 2], dy = p[i + 1] - kept[kept.length - 1];
            if (end || dx * dx + dy * dy > 25) kept.addAll([p[i], p[i + 1]]);
          }
          lines.add(Float32List.fromList(kept));
          kinds.add(into);
        }
        continue;
      }

      final text = (about['name:en'] ?? about['name:latin'] ?? about['name']) as String? ?? '';
      if (text.isEmpty || text.length > 34) continue;
      double lx, ly, angle = 0, from;
      double rank = (about['rank'] as int? ?? 40).toDouble();
      if (name == 'place') {
        (lx, ly) = (found.first[0], found.first[1]);
        final step = switch (kind) {
          'city' => (0.0, 4.0),
          'town' => (10.0, 9.5),
          'suburb' => (20.0, rank < 24 ? 11.4 : 12.3),
          'village' => (30.0, 12.6),
          'quarter' || 'neighbourhood' => (40.0, 13.3),
          _ => (null, 0.0),
        };
        if (step.$1 == null) continue;
        rank += step.$1!;
        from = step.$2;
      } else {
        // Written once per street in this piece, on its longest straight bit
        if (!seen.add(text)) continue;
        var best = 0.0;
        (lx, ly) = (0, 0);
        for (final p in found) {
          for (var i = 0; i + 3 < p.length; i += 2) {
            final dx = p[i + 2] - p[i], dy = p[i + 3] - p[i + 1], d = dx * dx + dy * dy;
            if (d <= best) continue;
            best = d;
            lx = (p[i] + p[i + 2]) / 2;
            ly = (p[i + 1] + p[i + 3]) / 2;
            angle = math.atan2(dy, dx);
          }
        }
        if (angle > math.pi / 2) angle -= math.pi;
        if (angle < -math.pi / 2) angle += math.pi;
        final big = kind == 'motorway' || kind == 'trunk' || kind == 'primary';
        rank = 100 + (big ? 0 : (kind == 'secondary' ? 10 : 20)) - math.sqrt(best) / extent;
        from = big ? 14.6 : (kind == 'secondary' ? 15.1 : 15.9);
      }
      // A name near the edge is in the next piece as well
      if (lx < 0 || ly < 0 || lx >= extent || ly >= extent) continue;
      names.add((text, (x + lx / extent) / world, (y + ly / extent) / world, rank, from, angle));
    }
  }
  return (extent: size, lines: lines, kinds: kinds, names: names);
}

/// Where the shapes come from: memory, then this phone, then the internet.
class RoadData {
  RoadData._();
  static final RoadData instance = RoadData._();

  static const _info = 'https://tiles.openfreemap.org/planet';
  // A browser says who it is by itself, and doesn't let a page change it
  static const _agent = kIsWeb ? null : {'User-Agent': 'Ridify/2.0 (ridify.onrender.com)'};
  static const _saved = 'map_source';
  static const _deepest = 14, _keep = Duration(days: 30);

  final _client = http.Client();
  final _memory = <(int, int, int), _Shapes>{};
  final _coming = <(int, int, int), Future<_Shapes>>{};

  /// Goes up whenever new names arrived.
  final arrived = ValueNotifier(0);
  String? _address;
  Future<bool>? _opening;

  /// False when the map data can't be reached and never was.
  Future<bool> open() => _opening ??= _open().then((ok) {
    if (!ok) _opening = null; // the next map tries again
    return ok;
  });

  Future<bool> _open() async {
    final store = await SharedPreferences.getInstance();
    _address = store.getString(_saved);
    Future<bool> ask() async {
      try {
        final res = await _client.get(Uri.parse(_info), headers: _agent).timeout(const Duration(seconds: 6));
        if (res.statusCode != 200) return false;
        final to = ((jsonDecode(res.body) as Map)['tiles'] as List).first as String;
        if (!to.startsWith('https://')) return false;
        _address = to;
        await store.setString(_saved, to);
        return true;
      } catch (e) {
        debugPrint('Map data: $e');
        return false;
      }
    }

    if (_address == null) return ask();
    unawaited(ask()); // the address changes every week; the old one works for now
    return true;
  }

  Iterable<_Shapes> get _loaded => _memory.values;

  Future<_Shapes> _get(int z, int x, int y) {
    final key = (z, x, y), has = _memory.remove(key);
    if (has != null) {
      _memory[key] = has; // used last
      return Future.value(has);
    }
    return _coming[key] ??= _fetch(key).whenComplete(() {
      // Without giving it back: remove returns this very future, which would
      // then wait for itself for ever
      _coming.remove(key);
    });
  }

  Future<_Shapes> _fetch((int, int, int) key) async {
    final (z, x, y) = key;
    final bytes = await _bytes(z, x, y);
    final raw = await compute(_readPiece, (bytes, z, x, y));
    final areas = [for (var i = 0; i < _firstRoad; i++) Path()..fillType = PathFillType.evenOdd];
    final roads = [for (var i = 0; i < _roadKinds; i++) <_Line>[]];
    for (final (n, p) in raw.lines.indexed) {
      if (p.length < 4) continue;
      final kind = raw.kinds[n];
      kind < _firstRoad ? _Line(p).addTo(areas[kind]) : roads[kind - _firstRoad].add(_Line(p));
    }
    final shapes = _Shapes(raw.extent, areas, roads, [
      for (final n in raw.names) _Name(n.$1, n.$2, n.$3, n.$4, n.$5, n.$6),
    ]);
    _memory[key] = shapes;
    while (_memory.length > 40) {
      _memory.remove(_memory.keys.first);
    }
    arrived.value++;
    return shapes;
  }

  Future<Uint8List> _bytes(int z, int x, int y) async {
    final name = '$z-$x-$y', old = await MapStore.read(name);
    if (old != null && DateTime.now().difference(old.$2) < _keep) return old.$1;
    try {
      final url = _address!.replaceAll('{z}', '$z').replaceAll('{x}', '$x').replaceAll('{y}', '$y');
      final res = await _client.get(Uri.parse(url), headers: _agent).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) throw http.ClientException('Map piece $z/$x/$y: ${res.statusCode}');
      unawaited(MapStore.write(name, res.bodyBytes));
      return res.bodyBytes;
    } catch (_) {
      if (old != null) return old.$1; // an old map is better than none
      rethrow;
    }
  }
}

/// Paints one square of the map.
@immutable
class _Square extends ImageProvider<_Square> {
  const _Square(this.z, this.x, this.y, this.density);
  final int z, x, y;
  final double density;

  static const land = Color(0xFFEFEFEF);
  static const _areas = [Color(0xFFE1E8DD), Color(0xFFD3DEE6), Color(0xFFE6E6E7)];
  static const _edge = Color(0xFFD9D9D9);

  /// Road widths on screen at each zoom, small roads first.
  static const _at = [11.0, 11.9, 12.7, 13.4, 14.9, 16.5, 18.0];
  static const _widths = [
    [0.0, 0.0, 0.0, 0.0, 1.6, 5.0, 9.0],
    [0.0, 0.0, 0.5, 1.1, 4.6, 9.5, 17.0],
    [0.5, 0.8, 1.2, 2.4, 6.5, 12.0, 21.0],
    [1.2, 1.7, 2.2, 3.6, 8.5, 14.0, 24.0],
    [2.0, 2.6, 3.4, 5.0, 10.0, 16.0, 27.0],
    [3.2, 4.0, 4.6, 6.4, 12.0, 18.0, 30.0],
  ];

  static double _width(int kind, double zoom) {
    final w = _widths[kind];
    if (zoom <= _at.first) return w.first * math.pow(1.35, zoom - _at.first);
    for (var i = 1; i < _at.length; i++) {
      if (zoom <= _at[i]) return w[i - 1] + (w[i] - w[i - 1]) * (zoom - _at[i - 1]) / (_at[i] - _at[i - 1]);
    }
    return w.last * math.pow(1.6, zoom - _at.last);
  }

  @override
  Future<_Square> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Square key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(_paint());

  // One at a time, so a screen full of squares never holds up a frame
  static Future<void> _turn = Future.value();

  Future<ImageInfo> _paint() async {
    // Data for one zoom less covers four squares, and has less clutter in it
    final from = (z - 1).clamp(0, RoadData._deepest), f = 1 << (z - from);
    final shapes = await RoadData.instance._get(from, x ~/ f, y ~/ f);
    final before = _turn, done = Completer<void>();
    _turn = done.future;
    await before;
    try {
      const side = 256.0;
      final recorder = ui.PictureRecorder(), canvas = Canvas(recorder);
      canvas.scale(density);
      canvas.drawColor(land, BlendMode.src);
      final k = side * f / shapes.extent;
      canvas.translate(-(x % f) * side, -(y % f) * side);
      canvas.scale(k);
      for (final (i, p) in shapes.areas.indexed) {
        canvas.drawPath(p, Paint()..color = _areas[i]);
      }
      Paint line(double width, Color color) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width / k
        ..color = color;
      final zoom = z.toDouble();
      // Only the roads that cross this square, a handful to a path: one path
      // with a whole city in it takes seconds to draw
      final here = Rect.fromLTWH((x % f) * side / k, (y % f) * side / k, side / k, side / k);
      final paths = <(int, Path)>[];
      for (final (i, all) in shapes.roads.indexed) {
        final w = _width(i, zoom);
        if (w < .3) continue;
        final near = here.inflate((w + 2) / k);
        var n = 0;
        for (final l in all) {
          if (!near.overlaps(l.box.inflate(1))) continue;
          if (n++ % 24 == 0) paths.add((i, Path()));
          l.addTo(paths.last.$2);
        }
      }
      for (final edge in [true, false]) {
        for (final (i, p) in paths) {
          final w = _width(i, zoom);
          if (edge && w < 1.4) continue;
          canvas.drawPath(p, line(edge ? w + 1.6 : w, edge ? _edge : const Color(0xFFFFFFFF)));
        }
      }
      final picture = recorder.endRecording(), px = (side * density).round();
      final image = await picture.toImage(px, px);
      picture.dispose();
      return ImageInfo(image: image, scale: density);
    } finally {
      // Never two squares in one frame, or dragging the map would stutter
      Timer(const Duration(milliseconds: 12), done.complete);
    }
  }

  @override
  bool operator ==(Object other) =>
      other is _Square && other.z == z && other.x == x && other.y == y && other.density == density;

  @override
  int get hashCode => Object.hash(z, x, y, density);
}

class _Squares extends TileProvider {
  _Squares(this.density);
  final double density;

  @override
  ImageProvider getImage(TileCoordinates at, TileLayer options) => _Square(at.z, at.x, at.y, density);
}

/// The whole map: the roads, and a few names on top that never blur or tilt.
class RoadMap extends StatefulWidget {
  const RoadMap({super.key, this.names = true});
  final bool names;

  @override
  State<RoadMap> createState() => _RoadMapState();
}

class _RoadMapState extends State<RoadMap> {
  _Squares? _squares;

  @override
  Widget build(BuildContext context) {
    final density = MediaQuery.devicePixelRatioOf(context);
    if (_squares?.density != density) _squares = _Squares(density);
    return Stack(
      children: [
        TileLayer(
          tileProvider: _squares!,
          maxNativeZoom: 19,
          maxZoom: 20,
          keepBuffer: 1,
          errorTileCallback: (tile, error, _) => debugPrint('Map square ${tile.coordinates}: $error'),
          evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
          tileDisplay: const TileDisplay.fadeIn(duration: Duration(milliseconds: 200)),
        ),
        if (widget.names)
          IgnorePointer(
            child: Builder(
              builder: (context) => CustomPaint(size: Size.infinite, painter: _NamesPainter(MapCamera.of(context))),
            ),
          ),
      ],
    );
  }
}

class _NamesPainter extends CustomPainter {
  _NamesPainter(this.camera) : super(repaint: RoadData.instance.arrived);
  final MapCamera camera;

  static final _set = <String, (TextPainter, TextPainter)>{};

  static (TextPainter, TextPainter) _letters(String text, bool street) => _set.putIfAbsent('$street$text', () {
    if (_set.length > 500) _set.clear();
    TextPainter make(Paint? around) => TextPainter(
      text: TextSpan(
        text: text,
        style: around == null
            ? T.of(street ? 10.5 : 12.5, 600, color: const Color(0xFF55555A), height: 1.15)
            : T.of(street ? 10.5 : 12.5, 600, height: 1.15).copyWith(foreground: around),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: street ? 200 : 110);
    return (
      make(
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xE6F4F4F4),
      ),
      make(null),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final zoom = camera.zoom, world = 256 * math.pow(2, zoom).toDouble();
    final middle = camera.projectAtZoom(camera.center);
    final turn = camera.rotationRad, sin = math.sin(turn), cos = math.cos(turn);
    final near = (Offset.zero & size).inflate(40);
    final want = <String, (_Name, Offset)>{};
    for (final piece in RoadData.instance._loaded) {
      for (final n in piece.names) {
        if (zoom < n.from || n.rank < 10 && zoom > 14.5) continue;
        final dx = n.x * world - middle.dx, dy = n.y * world - middle.dy;
        final at = Offset(size.width / 2 + dx * cos - dy * sin, size.height / 2 + dx * sin + dy * cos);
        if (!near.contains(at)) continue;
        final other = want[n.text];
        if (other == null || n.rank < other.$1.rank) want[n.text] = (n, at);
      }
    }
    final order = want.values.toList()..sort((a, b) => a.$1.rank.compareTo(b.$1.rank));
    final taken = <Rect>[];
    for (final (n, at) in order) {
      final street = n.rank >= 60;
      final (edge, text) = _letters(n.text, street);
      final a = street ? n.angle + turn : 0.0;
      final w = text.width, h = text.height;
      final box = Rect.fromCenter(
        center: at,
        width: (w * math.cos(a)).abs() + (h * math.sin(a)).abs(),
        height: (w * math.sin(a)).abs() + (h * math.cos(a)).abs(),
      ).inflate(street ? 9 : 14);
      if (taken.any(box.overlaps)) continue;
      taken.add(box);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(a);
      edge.paint(canvas, Offset(-w / 2, -h / 2));
      text.paint(canvas, Offset(-w / 2, -h / 2));
      canvas.restore();
      if (taken.length > 22) break;
    }
  }

  @override
  bool shouldRepaint(_NamesPainter old) =>
      old.camera.zoom != camera.zoom || old.camera.center != camera.center || old.camera.rotation != camera.rotation;
}
