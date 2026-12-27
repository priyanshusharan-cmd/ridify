import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../core/place.dart';
import '../services/location_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/map.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import 'place_search_screen.dart';

/// Slide the map under the pin. Gives back a [Place].
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, required this.pin, this.start});

  /// "pickup" or "drop"
  final String pin;
  final LatLng? start;

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> with TickerProviderStateMixin, MapGlide {
  static const _delhi = LatLng(28.6315, 77.2167);
  late LatLng _spot = widget.start ?? _delhi;
  final _lifted = ValueNotifier(false);
  Timer? _settle;
  Place? _place;
  bool _naming = false, _locating = false, _setting = false;
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    widget.start == null ? _toMe(quiet: true) : _name();
  }

  @override
  void dispose() {
    _settle?.cancel();
    _lifted.dispose();
    super.dispose();
  }

  Future<void> _toMe({bool quiet = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    final p = await LocationService.getCurrentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (p != null) {
      // Also right when the map isn't there yet: it opens at this spot
      _spot = LatLng(p.latitude, p.longitude);
      _name();
      glideTo(LatLng(p.latitude, p.longitude), zoom: 16);
    } else if (!quiet) {
      Toast.bad(context, 'Turn on location for Ridify in Settings to use this.');
    } else {
      _name();
    }
  }

  void _moved(MapCamera cam, bool byHand) {
    if (byHand) stopGlide();
    _spot = cam.center;
    _lifted.value = true;
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      _lifted.value = false;
      if (byHand) HapticFeedback.selectionClick();
      _name();
    });
  }

  /// Looks up the address once the map has been still for a moment.
  Future<void> _name() async {
    final turn = ++_turn, at = _spot;
    setState(() => _naming = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted || turn != _turn) return;
    final name = await LocationService.reverseGeocode(at.latitude, at.longitude);
    if (!mounted || turn != _turn) return;
    setState(() {
      _naming = false;
      // The spot is what counts: a missing address must not block choosing it
      _place = Place(name ?? 'Pinned spot, ${at.latitude.toStringAsFixed(5)}, ${at.longitude.toStringAsFixed(5)}', at);
    });
  }

  Future<void> _choose() async {
    if (_setting) return;
    setState(() => _setting = true);
    _settle?.cancel();
    final at = _spot;
    if (_place == null || _place!.at != at) {
      _turn++;
      final name = await LocationService.reverseGeocode(at.latitude, at.longitude);
      if (!mounted) return;
      _place = Place(name ?? 'Pinned spot, ${at.latitude.toStringAsFixed(5)}, ${at.longitude.toStringAsFixed(5)}', at);
    }
    Navigator.pop(context, _place);
  }

  Future<void> _search() async {
    final p = await Navigator.push<Place>(
      context,
      MaterialPageRoute(
        builder: (_) => PlaceSearchScreen(hint: 'Search places', pin: widget.pin, withMap: false),
      ),
    );
    if (p == null || !mounted) return;
    setState(() => _place = p);
    glideTo(p.at, zoom: 16);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, safe = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: AfterOpening(
                    until: const ColoredBox(color: MapTiles.blank),
                    child: FlutterMap(
                      mapController: map,
                      options: MapOptions(
                        initialCenter: _spot,
                        initialZoom: 16,
                        minZoom: 4,
                        maxZoom: 19,
                        backgroundColor: MapTiles.blank,
                        backgroundGridOptions: null,
                        onPositionChanged: _moved,
                      ),
                      children: const [MapTiles()],
                    ),
                  ),
                ),
                const MapVeil(),
                // The tip of the pin is the exact middle of the map
                Center(
                  child: IgnorePointer(
                    child: SizedBox(
                      height: 140,
                      child: Column(
                        children: [
                          SizedBox(
                            height: 70,
                            child: ValueListenableBuilder(
                              valueListenable: _lifted,
                              builder: (_, up, _) => _Pin(up: up),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: kGutter,
                  right: kGutter,
                  top: safe.top + 8,
                  child: Container(
                    height: 58,
                    decoration: BoxDecoration(
                      color: c.bg,
                      borderRadius: BorderRadius.circular(Corner.card),
                      boxShadow: const [BoxShadow(color: Color(0x24000000), blurRadius: 18, offset: Offset(0, 5))],
                    ),
                    child: Row(
                      children: [
                        Pressable(
                          onTap: () => Navigator.maybePop(context),
                          label: 'Back',
                          child: SizedBox(
                            width: 54,
                            height: 58,
                            child: Center(child: RIcon(Ic.back, size: 22, color: c.ink)),
                          ),
                        ),
                        Expanded(
                          child: Pressable(
                            onTap: _search,
                            scale: .99,
                            child: SizedBox(
                              height: 58,
                              child: Row(
                                children: [
                                  RIcon(Ic.search, size: 19, color: c.sub),
                                  const SizedBox(width: 10),
                                  Text('Search places', style: T.of(17, 550, color: c.sub)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Positioned(left: 12, bottom: 34, child: MapCredit()),
                Positioned(
                  right: kGutter,
                  bottom: 44,
                  child: Column(
                    children: [
                      NorthButton(
                        map: map,
                        onTap: faceNorth,
                        icon: RIcon(Ic.compass, size: 22, color: c.ink),
                      ),
                      const SizedBox(height: 12),
                      _locating
                          ? Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                              child: const Dots(size: 5),
                            )
                          : RoundButton(Ic.locate, label: 'Go to where I am', size: 48, floating: true, onTap: _toMe),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -28),
            child: Container(
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(Corner.sheet)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: MediaQuery.textScalerOf(context).scale(62),
                    child: Swap(
                      alignment: Alignment.topLeft,
                      child: _naming || _place == null
                          ? const Column(
                              key: ValueKey('finding'),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: 6),
                                Bone(width: 190, height: 22),
                                SizedBox(height: 10),
                                Bone(width: 130, height: 14),
                              ],
                            )
                          : Column(
                              key: ValueKey(_place!.address),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _place!.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: T.of(24, 750, color: c.ink, height: 1.2, track: -.02),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _place!.detail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: T.note.copyWith(color: c.sub),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  RButton('Set as ${widget.pin}', busy: _setting, onTap: _choose),
                ],
              ),
            ),
          ),
          // Takes back the space the sheet overlaps
          SizedBox(
            height: (safe.bottom > 16 ? safe.bottom : 16) - 24 < 0 ? 0 : (safe.bottom > 16 ? safe.bottom : 16) - 24,
          ),
        ],
      ),
    );
  }
}

/// Lifts while the map moves and drops when it stops.
class _Pin extends StatelessWidget {
  const _Pin({required this.up});
  final bool up;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomCenter,
    clipBehavior: Clip.none,
    children: [
      AnimatedScale(
        scale: up ? .7 : 1,
        duration: Motion.fast,
        curve: Motion.out,
        child: Container(
          width: 20,
          height: 7,
          decoration: const BoxDecoration(
            color: Color(0x40000000),
            borderRadius: BorderRadius.all(Radius.elliptical(10, 3.5)),
          ),
        ),
      ),
      AnimatedSlide(
        offset: Offset(0, up ? -.24 : -.04),
        duration: up ? Motion.press : const Duration(milliseconds: 280),
        curve: Motion.out,
        child: CustomPaint(size: const Size(44, 58), painter: _PinPainter()),
      ),
    ],
  );
}

class _PinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, r = w / 2;
    final p = Path()
      ..moveTo(r, h)
      ..cubicTo(r * .72, h * .8, 0, h * .62, 0, r)
      ..arcToPoint(Offset(w, r), radius: Radius.circular(r))
      ..cubicTo(w, h * .62, r * 1.28, h * .8, r, h)
      ..close();
    canvas.drawShadow(p, const Color(0xFF000000), 5, false);
    canvas.drawPath(p, Paint()..color = const Color(0xFF000000));
    canvas.drawCircle(Offset(r, r), r * .36, Paint()..color = const Color(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(_PinPainter old) => false;
}
