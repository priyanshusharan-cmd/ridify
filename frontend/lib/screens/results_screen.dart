import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/place.dart';
import '../core/ride_view.dart';
import '../core/socket_service.dart';
import '../services/location_service.dart';
import '../services/ride_service.dart';
import '../ui/controls.dart';
import '../ui/film.dart';
import '../ui/icons.dart';
import '../ui/map.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/refresh.dart';
import '../ui/route_art.dart';
import '../ui/soft_list.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';

/// What someone is looking for.
class RideQuery {
  const RideQuery({required this.from, required this.to, required this.seats, required this.walk, this.leave});
  final Place from, to;
  final int seats;

  /// Metres to the pickup.
  final int walk;

  /// Null for right now.
  final DateTime? leave;

  String get when => leave == null
      ? 'today'
      : '${dayLabel(leave!).startsWith('To') ? dayLabel(leave!).toLowerCase() : dayLabel(leave!)} at ${clockLabel(leave!)}';
}

/// Free seats on our part of the route after [ride] changed. [searched] is the
/// same ride as the search returned it, with our part of the route.
@visibleForTesting
int seatsLeftFor(Map<String, dynamic> ride, dynamic searched) {
  if (!['available', 'accepted'].contains(ride['status'])) return 0;
  final int total = (ride['totalSeats'] as num?)?.toInt() ?? 0;
  final num start = searched['startIndex'] ?? 0;
  final num end = searched['endIndex'] ?? double.infinity;
  final spans = [for (final p in (ride['passengers'] as List? ?? [])) ?ride['riderDetails']?[p]];
  // The car is fullest right after someone boards, so checking those points is enough.
  int busiest = 0;
  for (final at in [start, ...spans.map((d) => (d['startIndex'] as num?) ?? 0)]) {
    if (at < start || at >= end) continue;
    int taken = 0;
    for (final d in spans) {
      if (((d['startIndex'] as num?) ?? 0) <= at && ((d['endIndex'] as num?) ?? double.infinity) > at) {
        taken += (d['seats'] as num?)?.toInt() ?? 1;
      }
    }
    if (taken > busiest) busiest = taken;
  }
  return total - busiest;
}

/// Looks for rides, then lists them. Stays up to date while it is open.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, required this.query, required this.userName, required this.userEmail});
  final RideQuery query;
  final String userName, userEmail;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  List<Map<String, dynamic>>? _all; // null while the first search runs
  bool _failed = false;
  String _vehicle = 'Any';
  RouteKind? _route;
  bool _cheapFirst = true;
  String? _booking;
  Timer? _soon, _poll;

  final _heard = <MapEntry<String, void Function(dynamic)>>[];
  RideQuery get q => widget.query;

  @override
  void initState() {
    super.initState();
    _first();
    _listen();
    if (kIsWeb) _poll = Timer.periodic(const Duration(seconds: 10), (_) => _search());
  }

  @override
  void dispose() {
    _soon?.cancel();
    _poll?.cancel();
    for (final h in _heard) {
      SocketService().off(h.key, h.value);
    }
    SocketService().leaveGlobalSearch();
    super.dispose();
  }

  /// The first search shows the road for a moment, so nothing flashes by.
  Future<void> _first() async {
    setState(() => _failed = false);
    final seen = Future<void>.delayed(const Duration(milliseconds: 1500));
    final found = await _ask();
    if (found != null) await seen;
    if (!mounted) return;
    setState(() => found == null ? _failed = true : _all = found);
  }

  Future<List<Map<String, dynamic>>?> _ask() async {
    final day = q.leave ?? DateTime.now();
    try {
      final rides = await RideService.searchRides(
        pickup: q.from.address,
        destination: q.to.address,
        seats: q.seats,
        vehicle: 'Any',
        date: '${day.day}/${day.month}/${day.year}',
        timeEpoch: q.leave == null ? null : '${q.leave!.millisecondsSinceEpoch}',
        lat: q.from.at.latitude,
        lng: q.from.at.longitude,
        destLat: q.to.at.latitude,
        destLng: q.to.at.longitude,
        radius: q.walk,
        userEmail: widget.userEmail,
      );
      return [for (final r in rides) SocketService.deepConvertMap(r)];
    } catch (e) {
      debugPrint('Search: $e');
      return null;
    }
  }

  /// Again, quietly. What is on screen stays if it fails.
  Future<void> _search({bool tell = false}) async {
    if (_all == null) return;
    final found = await _ask();
    if (!mounted) return;
    if (found != null) {
      setState(() => _all = found);
    } else if (tell) {
      Toast.bad(context, 'Couldn’t refresh. Try again.');
    }
  }

  void _listen() {
    void on(String event, void Function(Map<String, dynamic>) hear) {
      void handler(dynamic data) =>
          data is Map && mounted && _all != null ? hear(SocketService.deepConvertMap(data)) : null;
      SocketService().on(event, handler);
      _heard.add(MapEntry(event, handler));
    }

    void drop(Object? id) => setState(() => _all!.removeWhere((r) => r['_id'].toString() == id?.toString()));

    // A ride that is called off, has left or has ended can't be booked any more
    for (final e in ['ride_cancelled', 'ride_started', 'ride_ended']) {
      on(e, (m) => drop(m['rideId']));
    }
    on('ride_accepted', (m) {
      final ride = m['ride'];
      if (ride is Map && ride['status'] == 'full') drop(ride['_id']);
    });
    on('ride_updated', (m) {
      if (m['ride'] is! Map) return;
      final ride = SocketService.deepConvertMap(m['ride']);
      final i = _all!.indexWhere((r) => r['_id'].toString() == ride['_id']?.toString());
      if (i < 0) return;
      final left = seatsLeftFor(ride, _all![i]);
      setState(() {
        if (left < q.seats) {
          _all!.removeAt(i);
        } else {
          // Keep what only the search knows
          for (final k in ['computedFare', 'computedDistance', 'startIndex', 'endIndex']) {
            ride[k] = _all![i][k];
          }
          _all![i] = ride..['computedSeatsLeft'] = left;
        }
      });
    });
    // Someone posted a ride: search again to see whether it fits. Waiting a
    // moment turns several new rides into one search.
    on('ride_created', (_) {
      _soon?.cancel();
      _soon = Timer(const Duration(seconds: 2), () => mounted && _booking == null ? _search() : null);
    });
    SocketService().joinGlobalSearch();
  }

  List<Map<String, dynamic>> _shown({RouteKind? route, bool? cheap, bool useRoute = true}) {
    final kind = useRoute ? _route : route, up = cheap ?? _cheapFirst;
    num price(Map r) => (r['computedFare'] ?? r['fare'] ?? 0) as num;
    return [
      for (final r in _all ?? const <Map<String, dynamic>>[])
        if (!RideView(r).isRequested(widget.userEmail) &&
            !RideView(r).passengers.contains(widget.userEmail.toLowerCase().trim()) &&
            (_vehicle == 'Any' || RideView(r).vehicle.toLowerCase().contains(_vehicle.toLowerCase())) &&
            (kind == null || RouteKind.of(RideView(r).route) == kind))
          r,
    ]..sort((a, b) => up ? price(a).compareTo(price(b)) : price(b).compareTo(price(a)));
  }

  Future<void> _filters() async {
    var route = _route, cheap = _cheapFirst;
    final ok = await showSheet<bool>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final n = _shown(route: route, useRoute: false).length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Sort and filter', style: T.heading.copyWith(color: ctx.c.ink)),
                  ),
                  Pressable(
                    onTap: () => set(() => (route, cheap) = (null, true)),
                    child: SizedBox(
                      height: 44,
                      child: Center(
                        child: Text(
                          'Clear',
                          style: T.of(16, 700, color: ctx.c.ink).copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Price', style: T.of(16, 700, color: ctx.c.ink)),
              const SizedBox(height: 10),
              Choice<bool>(
                options: const {true: 'Lowest first', false: 'Highest first'},
                value: cheap,
                onChanged: (v) => set(() => cheap = v),
              ),
              const SizedBox(height: 20),
              Text('Route', style: T.of(16, 700, color: ctx.c.ink)),
              for (final (i, k) in [null, ...RouteKind.values].indexed) ...[
                if (i > 0) const Line(),
                RouteOption(kind: k, on: route == k, onTap: () => set(() => route = k)),
              ],
              const SizedBox(height: 14),
              RButton(
                n == 0 ? 'No rides match' : 'Show $n ride${n == 1 ? '' : 's'}',
                onTap: () => Navigator.pop(ctx, true),
                look: n == 0 ? Look.quiet : Look.main,
              ),
            ],
          );
        },
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _route = route;
      _cheapFirst = cheap;
    });
  }

  Future<void> _book(Map<String, dynamic> ride) async {
    if (_booking != null) return;
    setState(() => _booking = ride['_id'].toString());
    try {
      await RideService.requestRide(ride['_id'], {
        'riderName': widget.userName,
        'riderEmail': widget.userEmail,
        'seats': q.seats,
        'pickupLat': q.from.at.latitude,
        'pickupLng': q.from.at.longitude,
        'destLat': q.to.at.latitude,
        'destLng': q.to.at.longitude,
        'pickupLocation': q.from.address,
        'destination': q.to.address,
      });
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Toast.good(
        context,
        'Asked ${RideView(ride).driverName.split(' ').first} for ${q.seats == 1 ? 'a seat' : '${q.seats} seats'}',
      );
      Navigator.popUntil(context, (r) => r.isFirst);
    } catch (e) {
      debugPrint('Request: $e');
      if (!mounted) return;
      Toast.bad(context, e is TimeoutException ? 'That took too long. Try again.' : e.toString());
      _search(); // the ride is probably full or gone
    } finally {
      if (mounted) setState(() => _booking = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Handover(
      child: _failed
          ? _Failed(key: const ValueKey('failed'), onRetry: _first)
          : _all == null
          ? _Looking(key: const ValueKey('looking'), query: q)
          : _results(context),
    ),
  );

  Widget _results(BuildContext context) {
    final c = context.c,
        rides = _shown(),
        hidden = rides.isEmpty && _all!.isNotEmpty && (_vehicle != 'Any' || _route != null);
    final changed = _route != null || !_cheapFirst;
    return Column(
      key: const ValueKey('results'),
      children: [
        TopBar(
          title: q.to.name,
          subLines: 2,
          sub: 'From ${q.from.name}, ${q.when}, ${q.seats}\u00A0seat${q.seats == 1 ? '' : 's'}',
        ),
        Padding(
          padding: const EdgeInsets.only(left: kGutter, right: kGutter, bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Chips<String>(
                    options: const {'Any': 'Any', 'Sedan': 'Sedan', 'SUV': 'SUV', 'Bike': 'Bike'},
                    value: _vehicle,
                    onChanged: (v) => setState(() => _vehicle = v),
                  ),
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  RoundButton(Ic.filter, label: 'Sort and filter${changed ? ', on' : ''}', size: 44, onTap: _filters),
                  if (changed)
                    Positioned(
                      right: 1,
                      top: 1,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: c.ink,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.bg, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshPage(
            onRefresh: () => _search(tell: true),
            slivers: [
              if (rides.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _None(hidden: hidden, vehicle: _vehicle),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(kGutter, 0, kGutter, MediaQuery.paddingOf(context).bottom + 16),
                  sliver: SliverToBoxAdapter(
                    child: AnimatedSwitcher(
                      duration: Motion.fast,
                      child: SoftList(
                        // Another order or filter is another list, not a shuffle
                        key: ValueKey('$_vehicle$_route$_cheapFirst'),
                        gap: 12,
                        children: [
                          for (final (i, r) in rides.indexed)
                            _RideCard(
                              r,
                              key: ValueKey(r['_id']),
                              first: i == 0,
                              seats: q.seats,
                              busy: _booking == r['_id'].toString(),
                              onBook: _booking != null && _booking != r['_id'].toString() ? null : () => _book(r),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (rides.isEmpty)
          Foot(
            child: hidden
                ? RButton(
                    'Clear filters',
                    onTap: () => setState(() {
                      _vehicle = 'Any';
                      _route = null;
                    }),
                  )
                : RButton('Change search', onTap: () => Navigator.pop(context)),
          ),
      ],
    );
  }
}

/// One way of driving, to choose from a list.
class RouteOption extends StatelessWidget {
  const RouteOption({super.key, required this.kind, required this.on, required this.onTap});
  final RouteKind? kind;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      selected: on,
      scale: .99,
      child: SizedBox(
        height: 68,
        child: Row(
          children: [
            RouteArt(kind, color: on ? c.ink : c.sub),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kind?.title ?? 'Any route', style: T.of(17, 700, color: c.ink, height: 1.25)),
                  Text(kind?.text ?? 'Show every ride', style: T.small.copyWith(color: c.sub)),
                ],
              ),
            ),
            AnimatedContainer(
              duration: Motion.press,
              curve: Motion.out,
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? c.accent : c.bg,
                border: Border.all(color: on ? c.accent : c.sub, width: 2),
              ),
              child: AnimatedOpacity(
                opacity: on ? 1 : 0,
                duration: Motion.press,
                child: RIcon(Ic.check, size: 15, color: c.onAccent, weight: 3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RideCard extends StatelessWidget {
  const _RideCard(
    this.raw, {
    super.key,
    required this.seats,
    required this.first,
    required this.busy,
    required this.onBook,
  });
  final Map<String, dynamic> raw;
  final int seats;
  final bool first, busy;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = RideView(raw), leaves = r.leaves;
    final fare = (raw['computedFare'] ?? raw['fare'] ?? 0) as num;
    final km = (raw['computedDistance'] as num?) ?? r.distance;
    final left = ((raw['computedSeatsLeft'] as num?)?.toInt() ?? r.freeSeats).clamp(0, 99);
    final bike = r.vehicle == 'Bike';
    final day = leaves == null ? 'Today' : dayLabel(leaves);
    final clock = leaves == null ? const ['Now', ''] : clockLabel(leaves).split(' ');
    return RCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
      child: Column(
        children: [
          SizedBox(
            height: 76,
            child: Row(
              children: [
                SizedBox(
                  width: 112,
                  child: Image.asset(
                    'assets/cars/${bike
                        ? 'bike'
                        : r.vehicle == 'SUV'
                        ? 'suv'
                        : 'sedan'}.webp',
                    height: bike ? 74 : null,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: clock[0],
                          style: T.figure(26, color: c.ink),
                          children: [
                            TextSpan(
                              text: ' ${clock[1]}',
                              style: T.of(15, 650, color: c.sub),
                            ),
                          ],
                        ),
                        maxLines: 1,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (day != 'Today') day,
                          day == 'Today' ? RouteKind.of(r.route).title : RouteKind.of(r.route).title.toLowerCase(),
                          if (km > 0) '${km.toStringAsFixed(km < 10 ? 1 : 0)} km',
                        ].join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.note.copyWith(color: c.sub),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      rupees(fare),
                      semanticsLabel: '${fare.round()} rupees a seat',
                      style: T.figure(28, color: c.ink),
                    ),
                    if (seats > 1) ...[
                      const SizedBox(height: 2),
                      Text('a seat', style: T.small.copyWith(color: c.sub)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Line(),
          const SizedBox(height: 10),
          Row(
            children: [
              Avatar(r.driverName, size: 40),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NameTag(r.driverName, verified: r.driverVerified, size: 16),
                    Text(
                      '${r.vehicle}, $left seat${left == 1 ? '' : 's'} left',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.small.copyWith(color: c.sub),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              RButton(
                'Book',
                height: 46,
                fontSize: 16,
                expand: false,
                busy: busy,
                look: first ? Look.main : Look.quiet,
                onTap: onBook,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The road there, driven once, while the search runs.
class _Looking extends StatefulWidget {
  const _Looking({super.key, required this.query});
  final RideQuery query;
  @override
  State<_Looking> createState() => _LookingState();
}

class _LookingState extends State<_Looking> with TickerProviderStateMixin, MapGlide {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));
  List<LatLng> _road = [];
  List<double> _marks = []; // metres from the start to each point

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = widget.query.from.at, b = widget.query.to.at;
    final route = await LocationService.fetchOsrmRoute(
      a.longitude,
      a.latitude,
      b.longitude,
      b.latitude,
      overview: 'simplified',
    );
    if (!mounted || route == null) return;
    final road = [
      for (final p in route['geometry']['coordinates'] as List)
        LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()),
    ];
    if (road.length < 2) return;
    const d = Distance();
    var sum = 0.0;
    _marks = [0, for (var i = 1; i < road.length; i++) sum += d(road[i - 1], road[i])];
    setState(() => _road = road);
    Motion.calm(context) ? _run.value = 1 : _run.repeat();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  (LatLng, double, List<LatLng>) _at(double t) {
    final want = _marks.last * t;
    var i = _marks.indexWhere((m) => m >= want);
    if (i < 1) i = 1;
    final a = _road[i - 1], b = _road[i], gap = _marks[i] - _marks[i - 1];
    final k = gap == 0 ? 0.0 : (want - _marks[i - 1]) / gap;
    final at = LatLng(a.latitude + (b.latitude - a.latitude) * k, a.longitude + (b.longitude - a.longitude) * k);
    return (at, (const Distance().bearing(a, b) + 360) % 360, [..._road.take(i), at]);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, q = widget.query, top = MediaQuery.paddingOf(context).top;
    return Column(
      children: [
        SizedBox(
          height: 290 + top,
          child: Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: AfterOpening(
                    until: const ColoredBox(color: MapTiles.blank),
                    child: FlutterMap(
                      mapController: map,
                      options: MapOptions(
                        initialCameraFit: CameraFit.coordinates(
                          coordinates: [q.from.at, q.to.at],
                          padding: EdgeInsets.fromLTRB(60, top + 66, 60, 76),
                          maxZoom: 15,
                        ),
                        backgroundColor: MapTiles.blank,
                        backgroundGridOptions: null,
                        interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                      ),
                      children: [
                        const MapTiles(),
                        AnimatedBuilder(
                          animation: _run,
                          builder: (context, _) {
                            if (_road.isEmpty) return const SizedBox.shrink();
                            // Drives there, waits a moment, sets off again
                            final (at, heading, done) = _at(Curves.easeInOut.transform((_run.value / .86).clamp(0, 1)));
                            return Stack(
                              children: [
                                PolylineLayer(
                                  polylines: [
                                    roadLine(_road, color: const Color(0xFF9A9A9A)),
                                    roadLine(done),
                                  ],
                                ),
                                MarkerLayer(
                                  markers: [
                                    spotMarker(q.from.at, start: true),
                                    spotMarker(q.to.at, start: false),
                                    carMarker(at, heading, length: 54),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                        if (_road.isEmpty)
                          MarkerLayer(markers: [spotMarker(q.from.at, start: true), spotMarker(q.to.at, start: false)]),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: -1,
                height: 90,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [c.bg.withValues(alpha: 0), c.bg],
                      ),
                    ),
                  ),
                ),
              ),
              const MapVeil(),
              Positioned(
                left: kGutter,
                top: top + 8,
                child: RoundButton(Ic.back, label: 'Back', floating: true, onTap: () => Navigator.pop(context)),
              ),
              Positioned(right: 12, top: top + 10, child: const MapCredit()),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: kGutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Looking for rides', style: T.heading.copyWith(color: c.ink)),
                const SizedBox(height: 5),
                Text(
                  '${q.from.name} to ${q.to.name}, ${q.when}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: T.note.copyWith(color: c.sub),
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < 3; i++)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: RCard(
                      child: Row(
                        children: [
                          Bone(width: 46, height: 46, radius: 23),
                          SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [Bone(width: 118, height: 14), SizedBox(height: 10), Bone(width: 76, height: 12)],
                          ),
                          Spacer(),
                          Bone(width: 54, height: 26),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Foot(
          child: RButton('Cancel search', look: Look.outline, onTap: () => Navigator.pop(context)),
        ),
      ],
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const TopBar(title: ''),
      const Expanded(
        child: Center(
          child: Blank(
            icon: Ic.cloudoff,
            title: 'Couldn’t search',
            text: 'Check your internet and try again. Your trip is still filled in.',
          ),
        ),
      ),
      Foot(child: RButton('Try again', onTap: onRetry)),
    ],
  );
}

class _None extends StatelessWidget {
  const _None({required this.hidden, required this.vehicle});

  /// There are rides, but the filters hide them all.
  final bool hidden;
  final String vehicle;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (title, text) = hidden
        ? (
            vehicle == 'Any'
                ? 'No rides match these filters'
                : 'No ${vehicle == 'SUV' ? 'SUV' : vehicle.toLowerCase()} rides right now',
            'There are other rides on this route. Clear the filters to see them.',
          )
        : (
            'No rides on this route yet',
            'Try a different time or a longer walk. New rides are posted all the time, so pull down to check again.',
          );
    return Column(
      children: [
        Stack(
          children: [
            const SizedBox(
              width: double.infinity,
              child: AspectRatio(
                aspectRatio: 1320 / 1130,
                child: LoopFilm('road', ratio: 1320 / 1130, label: 'Cars on a snowy mountain road'),
              ),
            ),
            for (final up in [true, false])
              Positioned(
                left: 0,
                right: 0,
                top: up ? -1 : null,
                bottom: up ? null : -1,
                height: up ? 70 : 96,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: up ? Alignment.topCenter : Alignment.bottomCenter,
                      end: up ? Alignment.bottomCenter : Alignment.topCenter,
                      colors: [c.bg, c.bg.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 6, 30, 20),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, style: T.of(31, 750, color: c.ink, height: 1.12, track: -.03)),
              ),
              const SizedBox(height: 10),
              Text(
                text,
                textAlign: TextAlign.center,
                style: T.of(16, 450, color: c.sub, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
