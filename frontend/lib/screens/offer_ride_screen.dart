import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import '../core/constants.dart';
import '../core/feature_flags.dart';
import '../core/place.dart';
import '../core/ride_view.dart';
import '../services/location_service.dart';
import '../services/ride_service.dart';
import '../ui/controls.dart';
import '../ui/film.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/route_art.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import '../ui/trip_form.dart';
import '../ui/when_sheet.dart';
import 'map_picker_screen.dart';
import 'place_search_screen.dart';

/// Share empty seats: which vehicle, where, when, how and for how much.
class OfferRideScreen extends StatefulWidget {
  const OfferRideScreen({super.key, required this.userName, required this.userEmail});
  final String userName, userEmail;

  @override
  State<OfferRideScreen> createState() => _OfferRideScreenState();
}

class _OfferRideScreenState extends State<OfferRideScreen> {
  Place? _from, _to;
  DateTime? _leave;
  String _vehicle = 'Sedan';
  RouteKind _route = RouteKind.nonstop;
  int _seats = 1, _price = 0;
  bool _posting = false;

  List<Map<String, dynamic>> _path = [];
  double _km = 0;

  int get _most => switch (_vehicle) {
    'Bike' => 1,
    'Sedan' => 4,
    _ => 6,
  };

  /// At most this many points of the road are kept, always with both ends.
  static List<Map<String, dynamic>> _thin(List<Map<String, dynamic>> all, int most) {
    if (all.length <= most) return all;
    final step = (all.length - 1) / (most - 1);
    return [for (var i = 0; i < most - 1; i++) all[(i * step).round()], all.last];
  }

  /// Counts questions about the road, so a slow answer for an old choice is ignored.
  int _turn = 0;
  Future<bool>? _asking;

  void _changed(VoidCallback set) {
    _turn++;
    setState(() {
      set();
      _path = [];
      _km = 0;
    });
    _asking = _road();
  }

  Future<bool> _road() async {
    final a = _from?.at, b = _to?.at;
    if (a == null || b == null) return false;
    final turn = _turn;
    // Long trips get a simplified road so the answer stays small
    final far = const Distance().as(LengthUnit.Kilometer, a, b) > 50;
    final route = await LocationService.fetchOsrmRoute(
      a.longitude,
      a.latitude,
      b.longitude,
      b.latitude,
      overview: far ? 'simplified' : 'full',
    );
    if (!mounted || turn != _turn || route == null) return false;
    setState(() {
      _km = (route['distance'] as num) / 1000;
      _path = _thin([
        for (final c in route['geometry']['coordinates'] as List) {'lng': c[0], 'lat': c[1]},
      ], kMaxRoutePoints);
    });
    return true;
  }

  Future<void> _ask({required bool from, bool map = false}) async {
    final near = (from ? _from : _to)?.at ?? _from?.at ?? _to?.at, pin = from ? 'pickup' : 'drop';
    final p = await Navigator.push<Place>(
      context,
      MaterialPageRoute(
        builder: (_) => map
            ? MapPickerScreen(pin: pin, start: near)
            : PlaceSearchScreen(hint: from ? 'Where from?' : 'Where to?', pin: pin, near: near),
      ),
    );
    if (p != null && mounted) _changed(() => from ? _from = p : _to = p);
  }

  Future<void> _when({bool clock = true}) async {
    final l = await askWhen(context, _leave, clock: clock);
    if (l != null && mounted) setState(() => _leave = l.at);
  }

  Future<bool> _typePrice() async {
    final p = await showSheet<int>(context, builder: (_) => _PriceSheet(_price));
    if (p == null || !mounted) return false;
    setState(() => _price = p);
    return true;
  }

  Future<void> _post() async {
    if (_posting) return;
    // Anything missing opens itself, so the button always does something
    if (_from == null) {
      await _ask(from: true);
      return;
    }
    if (_to == null) {
      await _ask(from: false);
      return;
    }
    if (_from!.sameSpot(_to!)) return Toast.bad(context, 'Pickup and drop are the same place.');
    if (_price <= 0) {
      await _typePrice();
      return;
    }

    setState(() => _posting = true);
    // The road may still be loading, or have failed earlier: try again
    if (_path.isEmpty) await _asking;
    if (_path.isEmpty && mounted) await _road();
    if (!mounted) return;
    if (_path.isEmpty || _km < kMinRideDistanceKm) {
      setState(() => _posting = false);
      return Toast.bad(
        context,
        _path.isEmpty
            ? 'Couldn’t find the road there. Try again.'
            : 'Rides need to be at least $kMinRideDistanceKm km long.',
      );
    }

    final now = DateTime.now();
    final at = _leave == null || _leave!.isBefore(now) ? now : _leave!;
    try {
      await RideService.createRide({
        'riderName': widget.userName,
        'riderEmail': widget.userEmail,
        'pickupLocation': _from!.address,
        'pickupLat': _from!.at.latitude,
        'pickupLng': _from!.at.longitude,
        'destination': _to!.address,
        'destLat': _to!.at.latitude,
        'destLng': _to!.at.longitude,
        'departureTime': '${at.day}/${at.month}/${at.year} at ${clockLabel(at)}',
        'departureEpoch': at.millisecondsSinceEpoch,
        'fare': _price,
        'status': 'available',
        'vehicleType': _vehicle,
        'totalSeats': _seats,
        'availableSeats': _seats,
        'routePath': _path,
        'totalDistance': _km,
        'routePreference': _route.key,
      });
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.pop(context, 'ride_posted');
      Toast.good(context, 'Your ride is up');
    } catch (e) {
      debugPrint('Offer: $e');
      if (mounted) Toast.bad(context, e is TimeoutException ? 'That took too long. Try again.' : e.toString());
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, all = _price * _seats;
    return Scaffold(
      body: Column(
        children: [
          TopBar(title: 'Offer a ride', sub: _km > 0 ? '${_km.toStringAsFixed(1)} km by road' : null),
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: kGutter),
                  // The vehicle takes the room the rest leaves, so the seats and the
                  // price are on screen without scrolling
                  sliver: SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      children: [
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 88),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(maxHeight: 170),
                                      child: AnimatedSwitcher(
                                        duration: Motion.base,
                                        switchInCurve: Motion.out,
                                        switchOutCurve: Curves.easeIn,
                                        child: _Turning(_vehicle.toLowerCase(), key: ValueKey(_vehicle)),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Choice<String>(
                          height: 46,
                          options: const {'Bike': 'Bike', 'Sedan': 'Sedan', 'SUV': 'SUV'},
                          value: _vehicle,
                          onChanged: (v) => setState(() {
                            _vehicle = v;
                            _seats = _seats.clamp(1, _most);
                          }),
                        ),
                        const SizedBox(height: 10),
                        RouteCard(
                          rowHeight: 62,
                          from: _from,
                          to: _to,
                          onFrom: () => _ask(from: true),
                          onTo: () => _ask(from: false),
                          onFromMap: () => _ask(from: true, map: true),
                          onToMap: () => _ask(from: false, map: true),
                          onSwap: () => _changed(() {
                            final from = _from;
                            _from = _to;
                            _to = from;
                          }),
                        ),
                        const SizedBox(height: 10),
                        WhenRow(leave: _leave, onDate: () => _when(clock: false), onTime: _when),
                        const SizedBox(height: 10),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (i, k)
                                  in (FeatureFlags.showFlexibleRouteOptions ? RouteKind.values : [RouteKind.nonstop])
                                      .indexed) ...[
                                if (i > 0) const SizedBox(width: 10),
                                Expanded(
                                  child: _RouteTile(k, on: _route == k, onTap: () => setState(() => _route = k)),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        RCard(
                          padding: const EdgeInsets.fromLTRB(16, 0, 14, 0),
                          child: Column(
                            children: [
                              _Amount(
                                title: 'Empty seats',
                                below: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Seats(filled: _seats, total: _most, size: 15),
                                ),
                                child: Stepper2(
                                  value: '$_seats',
                                  onLess: _seats > 1 ? () => setState(() => _seats--) : null,
                                  onMore: _seats < _most ? () => setState(() => _seats++) : null,
                                ),
                              ),
                              const Line(),
                              Pressable(
                                onTap: _typePrice,
                                scale: .985,
                                label: _price == 0
                                    ? 'Price per seat, not set'
                                    : 'Price per seat, ${rupees(_price)}, change',
                                child: _Amount(
                                  title: 'Price per seat',
                                  below: Text(
                                    _price == 0
                                        ? 'What each rider pays'
                                        : _seats == 1
                                        ? '${rupees(all)} for one rider'
                                        : '${rupees(all)} if all $_seats fill',
                                    style: T.small.copyWith(color: c.sub),
                                  ),
                                  child: AnimatedContainer(
                                    duration: Motion.fast,
                                    height: 48,
                                    padding: const EdgeInsets.symmetric(horizontal: 18),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(24)),
                                    child: Text(
                                      _price == 0 ? 'Set price' : rupees(_price),
                                      style: _price == 0 ? T.of(16, 700, color: c.ink) : T.figure(24, color: c.ink),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Inside, not around: a sliver that fills the rest doesn't count its padding
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Foot(
            child: RButton('Offer ride', busy: _posting, onTap: _post),
          ),
        ],
      ),
    );
  }
}

/// The chosen vehicle turns once to show itself, then stands still. Dragging it
/// sideways turns it by hand.
class _Turning extends StatefulWidget {
  const _Turning(this.name, {super.key});
  final String name;

  @override
  State<_Turning> createState() => _TurningState();
}

class _TurningState extends State<_Turning> {
  final _film = GlobalKey<LoopFilmState>();

  /// How far a finger goes for one full turn, so the near side stays under it.
  static const _round = 760.0;

  // Where the vehicle starts and ends in its film, so all three fill the space
  static const _room = {'sedan': (.26, .93), 'suv': (.16, .92), 'bike': (.075, 1.0)};

  @override
  Widget build(BuildContext context) {
    final (a, b) = _room[widget.name]!;
    const w = 1080 / 3, h = 666 / 3;
    return GestureDetector(
      onTap: () => _film.currentState?.again(),
      onHorizontalDragStart: (_) => _film.currentState?.grab(),
      onHorizontalDragUpdate: (d) => _film.currentState?.turn(d.delta.dx / _round),
      onHorizontalDragEnd: (d) => _film.currentState?.letGo(d.velocity.pixelsPerSecond.dx / _round),
      child: FittedBox(
        child: SizedBox(
          width: w,
          height: h * (b - a),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: 0,
                top: -a * h,
                width: w,
                height: h,
                child: LoopFilm(widget.name, key: _film, ratio: 1080 / 666, once: true, label: widget.name),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteTile extends StatelessWidget {
  const _RouteTile(this.kind, {required this.on, required this.onTap});
  final RouteKind kind;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, ink = on ? c.onAccent : c.ink;
    return Pressable(
      onTap: () {
        if (on) return;
        HapticFeedback.selectionClick();
        onTap();
      },
      selected: on,
      label: '${kind.title}. ${kind.short}',
      radius: Corner.card,
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.out,
        padding: const EdgeInsets.fromLTRB(8, 13, 8, 10),
        decoration: BoxDecoration(
          color: on ? c.accent : c.bg,
          borderRadius: BorderRadius.circular(Corner.card),
          border: Border.all(color: on ? c.accent : c.line, width: 1.5),
        ),
        child: Column(
          children: [
            RouteArt(kind, color: ink, width: 54),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(kind.title, style: T.of(15.5, 700, color: ink, height: 1.2)),
            ),
            const SizedBox(height: 3),
            Text(
              kind.short,
              textAlign: TextAlign.center,
              style: T.of(13.5, 450, color: on ? c.onAccent.withValues(alpha: .82) : c.sub, height: 1.25),
            ),
          ],
        ),
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({required this.title, required this.below, required this.child});
  final String title;
  final Widget below, child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 60),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: T.strong.copyWith(color: context.c.ink)),
              below,
            ],
          ),
        ),
        child,
      ],
    ),
  );
}

class _PriceSheet extends StatefulWidget {
  const _PriceSheet(this.now);
  final int now;
  @override
  State<_PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<_PriceSheet> {
  late final _text = TextEditingController(text: widget.now == 0 ? '' : '${widget.now}');

  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  int get _value => int.tryParse(_text.text) ?? 0;
  bool get _ok => _value > 0 && _value <= kMaxPriceRupees;
  void _set() => _ok ? Navigator.pop(context, _value) : null;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Price per seat', style: T.heading.copyWith(color: c.ink)),
        const SizedBox(height: 4),
        Text('Riders going only part of the way pay less.', style: T.note.copyWith(color: c.sub)),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _focus.requestFocus,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            // The sign stays next to the number, and both stay in the middle
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('₹', style: T.figure(56, color: _text.text.isEmpty ? c.lineStrong : c.ink)),
                const SizedBox(width: 3),
                Flexible(
                  child: IntrinsicWidth(
                    child: TextField(
                      controller: _text,
                      focusNode: _focus,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _set(),
                      style: T.figure(56, color: c.ink),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isCollapsed: true,
                        counterText: '',
                        hintText: '0',
                        hintStyle: T.figure(56, color: c.lineStrong),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_value > kMaxPriceRupees)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'The most you can ask is ${rupees(kMaxPriceRupees)}.',
              textAlign: TextAlign.center,
              style: T.note.copyWith(color: c.bad),
            ),
          ),
        RButton('Set price', onTap: _ok ? _set : null),
      ],
    );
  }
}
