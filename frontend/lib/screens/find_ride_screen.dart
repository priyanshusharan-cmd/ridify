import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/place.dart';
import '../services/location_service.dart';
import '../ui/controls.dart';
import '../ui/map.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import '../ui/trip_form.dart';
import 'map_picker_screen.dart';
import 'place_search_screen.dart';
import 'results_screen.dart';

/// Where, when, how many seats and how far you'll walk.
class FindRideScreen extends StatefulWidget {
  const FindRideScreen({super.key, required this.userName, required this.userEmail, this.to, this.leave});
  final String userName, userEmail;

  /// Already chosen on the way here.
  final Place? to;
  final DateTime? leave;

  @override
  State<FindRideScreen> createState() => _FindRideScreenState();
}

class _FindRideScreenState extends State<FindRideScreen> {
  Place? _from;
  late Place? _to = widget.to;
  late DateTime? _leave = widget.leave;
  int _seats = 1;
  double _walk = 1000;
  bool _locating = true;

  @override
  void initState() {
    super.initState();
    _whereAmI();
  }

  Future<void> _whereAmI() async {
    try {
      final p = await LocationService.getCurrentPosition();
      if (p == null) return;
      final name = await LocationService.reverseGeocode(p.latitude, p.longitude);
      // GPS can take a while: never replace a pickup chosen in the meantime
      if (mounted && _from == null) {
        setState(() => _from = Place(name ?? 'Current location', LatLng(p.latitude, p.longitude)));
      }
    } catch (e) {
      debugPrint('Where am I: $e');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _ask({required bool from, bool map = false}) async {
    final now = from ? _from : _to;
    final pin = from ? 'pickup' : 'drop';
    final near = now?.at ?? _from?.at;
    final p = await Navigator.push<Place>(
      context,
      MaterialPageRoute(
        builder: (_) => map
            ? MapPickerScreen(pin: pin, start: near)
            : PlaceSearchScreen(hint: from ? 'Where from?' : 'Where to?', pin: pin, near: near),
      ),
    );
    if (p == null || !mounted) return;
    setState(() => from ? _from = p : _to = p);
  }

  Future<void> _when() async {
    final l = await askWhen(context, _leave);
    if (l != null && mounted) setState(() => _leave = l.at);
  }

  void _search() {
    // Anything missing opens itself, so the button always does something
    if (_to == null) {
      _ask(from: false);
      return;
    }
    if (_from == null) {
      _ask(from: true);
      return;
    }
    if (_from!.sameSpot(_to!)) return Toast.bad(context, 'Pickup and drop are the same place.');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          query: RideQuery(from: _from!, to: _to!, seats: _seats, walk: _walk.round(), leave: _leave),
          userName: widget.userName,
          userEmail: widget.userEmail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: Column(
        children: [
          const TopBar(title: 'Find a ride'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
              children: [
                RouteCard(
                  from: _from,
                  to: _to,
                  locating: _locating && _from == null,
                  onFrom: () => _ask(from: true),
                  onTo: () => _ask(from: false),
                  onFromMap: () => _ask(from: true, map: true),
                  onToMap: () => _ask(from: false, map: true),
                  onSwap: () => setState(() {
                    final from = _from;
                    _from = _to;
                    _to = from;
                    _locating = false;
                  }),
                ),
                const SizedBox(height: 12),
                WhenRow(leave: _leave, onTap: _when),
                const SizedBox(height: 12),
                RCard(
                  padding: const EdgeInsets.fromLTRB(16, 11, 14, 11),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Seats', style: T.strong.copyWith(color: c.ink)),
                            Text('Up to 6', style: T.small.copyWith(color: c.sub)),
                          ],
                        ),
                      ),
                      Stepper2(
                        value: '$_seats',
                        onLess: _seats > 1 ? () => setState(() => _seats--) : null,
                        onMore: _seats < 6 ? () => setState(() => _seats++) : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Walk(from: _from?.at, metres: _walk, onChanged: (v) => setState(() => _walk = v)),
              ],
            ),
          ),
          Foot(child: RButton('Search rides', onTap: _search)),
        ],
      ),
    );
  }
}

/// How far to walk to the pickup, shown on the map around it.
class _Walk extends StatefulWidget {
  const _Walk({required this.from, required this.metres, required this.onChanged});
  final LatLng? from;
  final double metres;
  final ValueChanged<double> onChanged;

  @override
  State<_Walk> createState() => _WalkState();
}

class _WalkState extends State<_Walk> with TickerProviderStateMixin, MapGlide {
  static const _height = 158.0;

  /// The circle grows a little on screen while the map zooms out around it.
  static double _zoomFor(double metres, double latitude) {
    final shown = 34 + 34 * (metres / 2000); // points on screen
    return math.log(156543.034 * math.cos(latitude * math.pi / 180) * shown / metres) / math.ln2;
  }

  @override
  void didUpdateWidget(_Walk old) {
    super.didUpdateWidget(old);
    final at = widget.from;
    if (at == null || old.from == null) return;
    if (old.from != at) {
      glideTo(at, zoom: _zoomFor(widget.metres, at.latitude));
    } else if (old.metres != widget.metres) {
      stopGlide();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) glideTo(at, zoom: _zoomFor(widget.metres, at.latitude), duration: Motion.fast);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, at = widget.from, km = widget.metres / 1000;
    return RCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Corner.card - 1.5),
        child: Column(
          children: [
            AnimatedSize(
              duration: Motion.base,
              curve: Motion.out,
              alignment: Alignment.topCenter,
              child: at == null
                  ? const SizedBox(width: double.infinity)
                  : SizedBox(
                      height: _height,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ExcludeSemantics(
                              child: AfterOpening(
                                until: const ColoredBox(color: MapTiles.blank),
                                child: FlutterMap(
                                  mapController: map,
                                  options: MapOptions(
                                    initialCenter: at,
                                    initialZoom: _zoomFor(widget.metres, at.latitude),
                                    backgroundColor: MapTiles.blank,
                                    backgroundGridOptions: null,
                                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                                  ),
                                  children: [
                                    const MapTiles(),
                                    CircleLayer(
                                      circles: [
                                        CircleMarker(
                                          point: at,
                                          radius: widget.metres,
                                          useRadiusInMeter: true,
                                          color: const Color(0x24000000),
                                          borderColor: Colors.black,
                                          borderStrokeWidth: 2,
                                        ),
                                      ],
                                    ),
                                    MarkerLayer(markers: [spotMarker(at, start: true)]),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Positioned(right: 6, bottom: 0, child: MapCredit()),
                        ],
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Walk to pickup', style: T.strong.copyWith(color: c.ink)),
                  ),
                  Text(
                    km < 1 ? 'Up to ${widget.metres.round()} m' : 'Up to ${km.toStringAsFixed(1)} km',
                    style: T.of(16, 700, color: c.ink, figures: true),
                  ),
                ],
              ),
            ),
            SliderTheme(
              data: SliderThemeData(
                trackHeight: 5,
                activeTrackColor: c.ink,
                inactiveTrackColor: c.line,
                activeTickMarkColor: Colors.transparent,
                inactiveTickMarkColor: Colors.transparent,
                overlayColor: const Color(0x14000000),
                thumbColor: c.ink,
                thumbShape: const _RingThumb(),
                trackShape: const RoundedRectSliderTrackShape(),
                padding: const EdgeInsets.symmetric(horizontal: 26),
              ),
              child: SizedBox(
                height: 54,
                child: Slider(
                  value: widget.metres,
                  min: 100,
                  max: 2000,
                  divisions: 19,
                  semanticFormatterCallback: (v) => 'Up to ${v.round()} metres',
                  onChanged: widget.onChanged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingThumb extends SliderComponentShape {
  const _RingThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size.square(26);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final r = 13 + 2 * activationAnimation.value;
    context.canvas.drawCircle(center, r, Paint()..color = sliderTheme.thumbColor!);
    context.canvas.drawCircle(center, r - 6.5, Paint()..color = const Color(0xFFFFFFFF));
  }
}
