import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/feature_flags.dart';
import '../core/ride_view.dart';
import '../core/socket_service.dart';
import '../core/trip_plan.dart';
import '../main.dart';
import '../services/location_service.dart';
import '../services/ride_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/map.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import 'chat_screen.dart';
import 'driver_completing_screen.dart';
import 'live_panels.dart';
import 'rider_completing_screen.dart';

/// One ride, from getting ready to the last stop.
///
/// Shows one thing to do at a time. Before the driver starts there is no map
/// and no GPS; that begins only when the server says the ride has started.
class LiveTrackingScreen extends StatefulWidget {
  const LiveTrackingScreen({
    super.key,
    required this.rideId,
    this.isDriver = false,
    this.myName = 'Me',
    this.myEmail = '',
    this.ride,
  });
  final String rideId;
  final bool isDriver;
  final String myName, myEmail;

  /// What is already known about it, so nothing has to load first.
  final Map<String, dynamic>? ride;

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> with TickerProviderStateMixin, MapGlide {
  late final String _me = widget.myEmail.trim().toLowerCase();
  RideView? _ride;
  bool _failed = false;

  /// What is being sent to the server; one thing at a time.
  String? _busy;

  late final CarTrack _car;
  LatLng? _carAt, _myAt;

  /// Where the car has been. The last point is where it is driving to now.
  final _trail = <LatLng>[];
  final _trailGrew = ValueNotifier(0);

  /// Where people waiting for the driver are right now (driver only).
  final _waitingAt = <String, LatLng>{};

  final _road = RoadAhead();
  int _roadTurn = 0;
  DateTime _roadAsked = DateTime(0);

  Timer? _roadTimer, _pollTimer;
  StreamSubscription<Position>? _gps;

  /// GPS is only switched on once the driver has started the ride.
  bool _live = false;

  /// True once there is a real position. A made-up one is never shared.
  bool _located = false;
  bool _gpsOff = false;

  /// The map follows the ride until someone moves it.
  final _following = ValueNotifier(true);
  static const _behind = Color(0xFF9A9A9A);
  double _panel = 260;
  String _stepShown = '';
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _car = CarTrack(this)..addListener(() => _road.follow(_car.at!));
    if (widget.ride != null) _ride = RideView(widget.ride!);
    _listen();
    if (_ride?.started ?? false) _start();
    _sync();
    _roadTimer = Timer.periodic(const Duration(seconds: 30), (_) => _findRoad());
    if (kIsWeb) _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) => _sync());
    SocketService().addReconnectCallback(_reconnected);
  }

  @override
  void dispose() {
    _roadTimer?.cancel();
    _pollTimer?.cancel();
    _gps?.cancel();
    _car.dispose();
    _road.dispose();
    _following.dispose();
    _trailGrew.dispose();
    SocketService().removeReconnectCallback(_reconnected);
    for (final h in _heard) {
      SocketService().off(h.key, h.value);
    }
    SocketService().leaveRide(widget.rideId);
    super.dispose();
  }

  // ── News from the server ──────────────────────────────────────────────────

  final _heard = <MapEntry<String, void Function(dynamic)>>[];

  void _on(String event, void Function(Map<String, dynamic>) hear) {
    void handler(dynamic data) {
      if (data is! Map || !mounted) return;
      final m = SocketService.deepConvertMap(data);
      if ((m['rideId'] ?? m['_id'] ?? '').toString() == widget.rideId) hear(m);
    }

    SocketService().on(event, handler);
    _heard.add(MapEntry(event, handler));
  }

  /// Shows the ride that came with the news, or asks for it.
  void _take(Map<String, dynamic> m) {
    if (m['ride'] is! Map || m['publicView'] == true) {
      _sync();
      return;
    }
    setState(() => _ride = RideView(SocketService.deepConvertMap(m['ride'])));
    _newStep();
  }

  void _listen() {
    // Everything is listened to before joining, so nothing is missed
    _on('request_driver_location', (_) => _shareCar());
    _on('request_passenger_location', (_) => _shareMe());
    _on('passenger_location_update', (m) {
      final who = (m['email'] ?? '').toString(), lat = m['lat'], lng = m['lng'];
      if (!widget.isDriver || who.isEmpty || lat is! num || lng is! num) return;
      setState(() => _waitingAt[who] = LatLng(lat.toDouble(), lng.toDouble()));
    });
    _on('driver_location_update', (m) {
      final lat = m['lat'], lng = m['lng'];
      if (!widget.isDriver && lat is num && lng is num) _moveCar(LatLng(lat.toDouble(), lng.toDouble()));
    });
    for (final e in ['new_ride_request', 'ride_accepted', 'ride_updated', 'passenger_paid']) {
      _on(e, _take);
    }
    _on('ride_started', (m) {
      _start();
      _take(m);
    });
    _on('passenger_boarded', (m) {
      _waitingAt.remove(m['riderName']?.toString());
      _take(m);
      _findRoad();
    });
    _on('passenger_dropped', (m) {
      _waitingAt.remove(m['riderName']?.toString());
      if (!widget.isDriver && m['riderName'] == _me) {
        if (m['ride'] is Map) _ride = RideView(SocketService.deepConvertMap(m['ride']));
        return _pay(fallback: (m['fare'] as num?)?.toInt() ?? 0);
      }
      _take(m);
      _findRoad();
    });
    _on('driver_arrived', (m) {
      _take(m);
      if (widget.isDriver || m['riderName'] != _me || (_ride?.boarded.contains(_me) ?? false)) return;
      HapticFeedback.heavyImpact();
      Toast.good(context, '${firstName(_ride?.driverName ?? 'Your driver')} is here');
    });
    _on('passenger_kicked', (m) {
      _waitingAt.remove(m['kickedUser']?.toString());
      if (m['kickedUser'] == _me) return _removed();
      _take(m);
    });
    _on('ride_cancelled', (_) => _cancelled());
    _on('ride_ended', (m) {
      if (m['ride'] is Map) setState(() => _ride = RideView(SocketService.deepConvertMap(m['ride'])));
      if (widget.isDriver) return _finished();
      if (m['ride'] is Map && !_ride!.isAboard(_me)) return _removed();
      _pay();
    });
    SocketService().joinRide(widget.rideId);
  }

  /// Catches up on whatever happened while the connection was down.
  void _reconnected() {
    _sync();
    if (!_live) return;
    _askPositions();
    widget.isDriver ? _shareCar() : _shareMe();
  }

  bool _syncing = false;

  Future<void> _sync() async {
    if (_syncing || widget.rideId.isEmpty) return;
    _syncing = true;
    try {
      final r = RideView(await RideService.getRideById(widget.rideId));
      if (!mounted) return;
      if (r.cancelled) return _cancelled();
      if (!widget.isDriver) {
        if (!r.isAboard(_me)) return _removed();
        if (r.dropped.contains(_me) || r.finished) {
          _ride = r;
          if (r.hasPaid(_me)) {
            Toast.say(context, 'You’ve already paid for this ride');
            return Navigator.popUntil(context, (route) => route.isFirst);
          }
          return _pay();
        }
      }
      final first = _ride == null;
      setState(() {
        _ride = r;
        _failed = false;
      });
      if (widget.isDriver && r.finished) return _finished();
      if (r.started) _start();
      if (first) _findRoad();
      _newStep();
    } catch (e) {
      debugPrint('Ride did not load: $e');
      if (mounted && _ride == null) setState(() => _failed = true);
    } finally {
      _syncing = false;
    }
  }

  // ── Where everyone is ─────────────────────────────────────────────────────

  /// The only place that turns on GPS and sharing.
  void _start() {
    if (_live) return;
    _live = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _findMe();
      _askPositions();
      _findRoad();
      _frame();
    });
  }

  void _askPositions() => SocketService().socket.emit(
    widget.isDriver ? 'request_passenger_location' : 'request_driver_location',
    {'rideId': widget.rideId},
  );

  void _shareCar() {
    if (!widget.isDriver || !_live || !_located || _carAt == null) return;
    SocketService().socket.emit('driver_location_update', {
      'rideId': widget.rideId,
      'lat': _carAt!.latitude,
      'lng': _carAt!.longitude,
    });
  }

  bool get _waiting {
    final r = _ride;
    return r != null && r.passengers.contains(_me) && !r.boarded.contains(_me) && !r.dropped.contains(_me);
  }

  /// Riders share where they are with their driver only (the server makes sure
  /// of that), and only until they are picked up.
  void _shareMe() {
    if (widget.isDriver || !_live || !_located || _myAt == null || !_waiting) return;
    SocketService().socket.emit('passenger_location_update', {
      'rideId': widget.rideId,
      'lat': _myAt!.latitude,
      'lng': _myAt!.longitude,
    });
  }

  Future<void> _findMe() async {
    var allowed = false;
    try {
      allowed = await LocationService.ensurePermission();
    } catch (e) {
      debugPrint('GPS: $e');
    }
    if (!mounted) return;
    setState(() => _gpsOff = !allowed);
    if (!allowed) return;
    _gps?.cancel();
    _gps =
        (widget.isDriver
                ? LocationService.getDriverPositionStream()
                : LocationService.getPositionStream(distanceFilter: 10))
            .listen(_here, onError: (Object e) => debugPrint('GPS: $e'));
    // The stream can wait for the phone to move, so also ask right away
    final p = await LocationService.getCurrentPosition();
    if (p != null && mounted && !_located) _here(p);
  }

  void _here(Position p) {
    if (!mounted) return;
    _located = true;
    final at = LatLng(p.latitude, p.longitude);
    if (widget.isDriver) {
      _moveCar(at);
      _shareCar();
    } else {
      final first = _myAt == null;
      setState(() => _myAt = at);
      if (first) _frame();
      _shareMe();
    }
  }

  void _moveCar(LatLng at) {
    final first = _carAt == null;
    _carAt = at;
    _car.moveTo(at, calm: Motion.calm(context));
    if (_trail.isEmpty || const Distance()(_trail.last, at) > 8) _trail.add(at);
    _trailGrew.value++;
    if (_trail.length > 900) _trail.removeRange(0, 300);
    if (first) {
      setState(() {});
      _findRoad();
    } else if (!_road.isEmpty &&
        !_road.follow(at) &&
        DateTime.now().difference(_roadAsked) > const Duration(seconds: 10)) {
      _findRoad(); // took another way
    }
    if (_following.value) _frame();
  }

  List<LatLng> get _stops {
    final r = _ride;
    if (r == null) return const [];
    return widget.isDriver ? TripPlan.ahead(r) : TripPlan.aheadFor(r, _me);
  }

  Future<void> _findRoad() async {
    if (!_live || _ride == null) return;
    final points = [?_carAt, ..._stops];
    if (points.length < 2) return;
    final turn = ++_roadTurn;
    _roadAsked = DateTime.now();
    final route = await LocationService.fetchOsrmRouteVia([
      for (final p in points) [p.longitude, p.latitude],
    ], overview: 'full');
    if (!mounted || turn != _roadTurn || route == null) return;
    _road.show([
      for (final c in route['geometry']['coordinates'] as List)
        LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
    ], _car.at);
  }

  // ── The map ───────────────────────────────────────────────────────────────

  /// Brings what matters now into view, above the panel.
  void _frame() {
    if (!_live || !mounted) return;
    final r = _ride;
    LatLng? goal;
    if (r != null) {
      goal = widget.isDriver ? (TripPlan.of(r).current?.at ?? _stops.lastOrNull) : _stops.firstOrNull;
    }
    final points = [?_carAt, ?goal, if (!widget.isDriver && _waiting) ?_myAt];
    if (points.isEmpty) return;
    final top = MediaQuery.paddingOf(context).top;
    glideFit(points, padding: EdgeInsets.fromLTRB(64, top + 84, 64, _panel + 84), maxZoom: 15.8);
  }

  /// When the thing to do changes, the map looks at it again.
  void _newStep() {
    final r = _ride;
    if (r == null || !_live) return;
    final p = TripPlan.of(r);
    final step = widget.isDriver
        ? '${p.step}${p.current?.who.email}'
        : '${r.rider(_me).arrived}${r.rider(_me).boarded}';
    if (step == _stepShown) return;
    _stepShown = step;
    _following.value = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _frame());
  }

  Future<void> _directions(LatLng? at, String place) async {
    final to = at == null ? Uri.encodeComponent(place) : '${at.latitude},${at.longitude}';
    if (to.isEmpty) return Toast.bad(context, 'There’s no address for this stop.');
    await launchUrl(
      Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$to'),
      mode: LaunchMode.externalApplication,
    );
  }

  // ── What the buttons do ───────────────────────────────────────────────────

  /// Sends one thing to the server. With [ahead] the screen already shows the
  /// result; if it fails, the real state comes back.
  Future<bool> _do(String what, Future<void> Function() send, {void Function(Map<String, dynamic> raw)? ahead}) async {
    final r = _ride;
    if (_busy != null || r == null) return false;
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = what;
      if (ahead != null) {
        final raw = {...r.raw};
        for (final k in ['passengers', 'boardedPassengers', 'droppedPassengers', 'arrivedAt']) {
          raw[k] = [...(raw[k] as List? ?? const [])];
        }
        ahead(raw);
        _ride = RideView(raw);
      }
    });
    if (ahead != null) _newStep();
    try {
      await send();
      return true;
    } catch (e) {
      debugPrint('$what: $e');
      if (mounted) Toast.bad(context, e.toString());
      _sync();
      return false;
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _startRide() async {
    if (!await _do('start', () => RideService.startRide(widget.rideId)) || !mounted) return;
    // Not before the server agrees: this is what turns GPS on
    setState(() => _ride = RideView({..._ride!.raw, 'status': 'started'}));
    _start();
    _sync();
  }

  void _arrive(Rider who) => _do(
    'arrive',
    () => RideService.markDriverArrived(widget.rideId, who.email),
    ahead: (raw) => (raw['arrivedAt'] as List).add(who.email),
  );

  void _board(Rider who) => _do(
    'board',
    () => RideService.boardPassenger(widget.rideId, who.email),
    ahead: (raw) {
      (raw['boardedPassengers'] as List).add(who.email);
      (raw['arrivedAt'] as List).remove(who.email);
    },
  );

  Future<void> _drop(Rider who) async {
    if (await askCollect(context, who) != true || !mounted) return;
    _do(
      'drop',
      () => RideService.dropOffPassenger(widget.rideId, who.email),
      ahead: (raw) {
        (raw['boardedPassengers'] as List).remove(who.email);
        (raw['passengers'] as List).remove(who.email);
        (raw['droppedPassengers'] as List).add(who.email);
      },
    );
  }

  Future<void> _remove(Rider who, {bool missing = false}) async {
    final name = firstName(who.name);
    final yes = await confirm(
      context,
      title: missing ? 'Go without $name?' : 'Remove $name?',
      text: missing
          ? '$name loses the seat and is told that you left. Try the chat first.'
          : '$name loses the seat and is told right away.',
      yes: 'Remove $name',
      no: missing ? 'Keep waiting' : 'Go back',
      danger: true,
    );
    if (!yes || !mounted) return;
    _do(
      'remove',
      () => RideService.kickPassenger(widget.rideId, who.email),
      ahead: (raw) {
        for (final k in ['passengers', 'boardedPassengers', 'arrivedAt']) {
          (raw[k] as List).remove(who.email);
        }
      },
    );
  }

  Future<void> _finish() async {
    final aboard = _ride!.riders.where((r) => r.boarded && !r.dropped).toList();
    if (aboard.isNotEmpty && await askCollectAll(context, aboard) != true) return;
    if (!mounted) return;
    Map<String, dynamic>? done;
    if (!await _do('finish', () async => done = await RideService.endRide(widget.rideId)) || !mounted) return;
    setState(() => _ride = RideView(done!));
    _finished();
  }

  void _chat() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatScreen(
        myName: widget.myName,
        myEmail: widget.myEmail,
        otherName: widget.isDriver ? 'Group' : (_ride?.driverName ?? 'Driver'),
        rideId: widget.rideId,
      ),
    ),
  );

  void _openTrip() => showSheet<void>(
    context,
    builder: (_) => TripSheet(
      ride: () => _ride!,
      onRemove: (who) {
        Navigator.pop(context);
        _remove(who);
      },
    ),
  );

  void _openRider(Rider who) => showSheet<void>(
    context,
    builder: (_) => RiderSheet(
      who: who,
      onRemove: () {
        Navigator.pop(context);
        _remove(who);
      },
    ),
  );

  // ── Ways this screen ends ─────────────────────────────────────────────────

  /// Home hears the same news and may already have opened the last screen on
  /// top of this one. If not, open it, also when this ride was finished before:
  /// that is how someone gets back to an unpaid ride.
  bool get _alreadyOpen => navigatedRides.contains(widget.rideId) && ModalRoute.of(context)?.isCurrent != true;

  void _end(Widget page) {
    if (_leaving || !mounted || _alreadyOpen) return;
    navigatedRides.add(widget.rideId);
    _leaving = true;
    // After any open sheet has closed
    Future<void>.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
      }
    });
  }

  void _finished() => _end(DriverCompletingScreen(rideId: widget.rideId, initialRideData: _ride?.raw));

  void _pay({int fallback = 0}) {
    final fare = _ride?.detailsOf(_me) == null ? fallback : _ride!.rider(_me).fare;
    _end(
      RiderCompletingScreen(
        rideId: widget.rideId,
        myName: widget.myName,
        myEmail: widget.myEmail,
        fareAmount: fare,
        initialRideData: _ride?.raw,
      ),
    );
  }

  void _cancelled() {
    if (!mounted || _leaving) return;
    _leaving = true;
    Navigator.popUntil(context, (route) => route.isFirst);
    Toast.say(context, 'This ride was cancelled');
  }

  void _removed() => unawaited(_sayRemoved());

  Future<void> _sayRemoved() async {
    // Asking again must not stack sheets, and home may already show this
    if (_leaving || !mounted || _alreadyOpen) return;
    _leaving = true;
    navigatedRides.add(widget.rideId);
    await showSheet<void>(
      context,
      dismissible: false,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('You’re no longer on this ride', style: T.heading.copyWith(color: ctx.c.ink)),
          const SizedBox(height: 8),
          Text(
            'The driver removed you. You haven’t been charged, and you can look for another ride.',
            style: T.of(16, 450, color: ctx.c.sub, height: 1.4),
          ),
          const SizedBox(height: 22),
          RButton('OK', onTap: () => Navigator.pop(ctx)),
        ],
      ),
    );
    if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
  }

  // ── On screen ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final r = _ride;
    return Scaffold(
      body: Handover(
        child: r == null
            ? (_failed
                  ? RideFailed(key: const ValueKey('failed'), onRetry: _sync)
                  : const RideLoading(key: ValueKey('loading')))
            : _live
            ? KeyedSubtree(key: const ValueKey('live'), child: _map(context, r))
            : RideLobby(
                key: const ValueKey('lobby'),
                ride: r,
                me: _me,
                driving: widget.isDriver,
                starting: _busy == 'start',
                onRefresh: _sync,
                onStart: _startRide,
                onRider: _openRider,
                onChat: FeatureFlags.showChatButton ? _chat : null,
              ),
      ),
    );
  }

  Widget _map(BuildContext context, RideView r) {
    final c = context.c, top = MediaQuery.paddingOf(context).top, stops = _stops;
    final first = _carAt ?? stops.firstOrNull ?? _myAt ?? const LatLng(28.6315, 77.2167);
    return Stack(
      children: [
        Positioned.fill(
          child: AfterOpening(
            until: const ColoredBox(color: MapTiles.blank),
            child: FlutterMap(
              mapController: map,
              options: MapOptions(
                initialCenter: first,
                initialZoom: 14.5,
                maxZoom: 19,
                backgroundColor: MapTiles.blank,
                backgroundGridOptions: null,
                onMapReady: () => WidgetsBinding.instance.addPostFrameCallback((_) => _frame()),
                onPositionChanged: (_, byHand) {
                  if (!byHand) return;
                  stopGlide();
                  _following.value = false;
                },
              ),
              children: [
                const MapTiles(),
                ListenableBuilder(
                  listenable: Listenable.merge([_road, _trailGrew]),
                  builder: (context, _) => PolylineLayer(
                    polylines: [
                      if (_trail.length > 2) roadLine(_trail.sublist(0, _trail.length - 1), color: _behind),
                      if (_road.rest.length > 1) roadLine(_road.rest),
                    ],
                  ),
                ),
                // Only the short bits next to the car change on every frame
                ListenableBuilder(
                  listenable: _car,
                  builder: (context, _) => PolylineLayer(
                    polylines: [
                      if (_car.at != null && _trail.length > 1)
                        roadLine([_trail[_trail.length - 2], _car.at!], color: _behind),
                      if (_car.at != null && _road.rest.isNotEmpty) roadLine([_car.at!, _road.rest.first]),
                    ],
                  ),
                ),
                MarkerLayer(markers: _marks(r)),
                ListenableBuilder(
                  listenable: _car,
                  builder: (context, _) =>
                      MarkerLayer(markers: [if (_car.at != null) carMarker(_car.at!, _car.heading)]),
                ),
              ],
            ),
          ),
        ),
        const MapVeil(),
        Positioned(
          left: kGutter,
          top: top + 8,
          child: RoundButton(Ic.back, label: 'Back', floating: true, onTap: () => Navigator.maybePop(context)),
        ),
        if (_gpsOff)
          Positioned(
            left: 78,
            right: kGutter,
            top: top + 8,
            child: Align(
              alignment: Alignment.centerRight,
              child: _LocationOff(
                driving: widget.isDriver,
                onTap: () async {
                  await Geolocator.openAppSettings();
                },
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, kGutter, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const MapCredit(),
                    const Spacer(),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NorthButton(
                          map: map,
                          onTap: faceNorth,
                          icon: RIcon(Ic.compass, size: 22, color: c.ink),
                        ),
                        const SizedBox(height: 12),
                        ValueListenableBuilder(
                          valueListenable: _following,
                          builder: (context, on, _) => RoundButton(
                            Ic.locate,
                            label: 'Follow the ride',
                            size: 48,
                            floating: true,
                            fill: on ? null : c.accent,
                            ink: on ? null : c.onAccent,
                            onTap: () {
                              _following.value = true;
                              _frame();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _Sized(
                onSize: (h) {
                  if ((h - _panel).abs() < 1) return;
                  _panel = h;
                  if (_following.value) WidgetsBinding.instance.addPostFrameCallback((_) => _frame());
                },
                child: widget.isDriver ? _driverPanel(r) : _riderPanel(r),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Marker> _marks(RideView r) {
    if (!widget.isDriver) {
      final mine = TripPlan.of(r).stops.where((s) => s.who.email == _me);
      return [
        for (final s in mine)
          if (!s.done && s.at != null)
            s.kind == StopKind.pickup ? tagMarker(s.at!, 'Your pickup') : spotMarker(s.at!, start: false),
        if (_myAt != null && _waiting) Marker(point: _myAt!, width: 56, height: 56, child: const PersonDot()),
      ];
    }
    final p = TripPlan.of(r), end = TripPlan.ahead(r).lastOrNull;
    return [
      if (end != null && end != p.current?.at) spotMarker(end, start: false),
      for (final s in p.stops)
        if (!s.done && s.at != null && s != p.current && s.at != end)
          s.kind == StopKind.pickup
              ? Marker(
                  point: s.at!,
                  width: 34,
                  height: 34,
                  child: Avatar(s.who.name, size: 34, ring: Colors.white),
                )
              : spotMarker(s.at!, start: false),
      for (final e in _waitingAt.entries)
        if (r.passengers.contains(e.key) && !r.boarded.contains(e.key))
          Marker(point: e.value, width: 56, height: 56, child: const PersonDot()),
      if (p.current?.at != null)
        tagMarker(
          p.current!.at!,
          p.current!.kind == StopKind.pickup
              ? firstName(p.current!.who.name)
              : 'Drop ${firstName(p.current!.who.name)}',
        ),
    ];
  }

  Widget _driverPanel(RideView r) {
    final p = TripPlan.of(r), s = p.current, who = s?.who, name = who == null ? '' : firstName(who.name);
    final chat = FeatureFlags.showChatButton ? PanelTool(Ic.chat, 'Chat', _chat) : null;
    final then = p.next == null
        ? null
        : '${p.next!.kind == StopKind.pickup ? 'Pick up' : 'Drop'} ${firstName(p.next!.who.name)} at ${p.next!.place}';
    final dropped = r.riders.where((x) => x.dropped).toList();
    final aboard = r.riders.where((x) => x.boarded && !x.dropped).toList();
    final end = placeName((r.raw['destination'] ?? '').toString());

    return switch (p.step) {
      DriverStep.goToPickup => StepPanel(
        id: 'go${who!.email}',
        plan: p,
        title: 'Pick up $name',
        sub: s!.place,
        tools: [PanelTool(Ic.nav, 'Directions', () => _directions(s.at, who.from)), ?chat],
        main: 'I’ve arrived',
        onMain: () => _arrive(who),
        then: then,
        onTrip: _openTrip,
      ),
      DriverStep.waitForRider => StepPanel(
        id: 'wait${who!.email}',
        plan: p,
        title: 'Waiting for $name',
        sub: 'They know you’re at ${s!.place}',
        trailing: const Dots(size: 9),
        tools: [?chat, PanelTool(Ic.user, 'Not here?', () => _remove(who, missing: true))],
        main: '$name is in',
        onMain: () => _board(who),
        then: then,
        onTrip: _openTrip,
      ),
      DriverStep.dropRider => StepPanel(
        id: 'drop${who!.email}',
        plan: p,
        title: 'Drop off $name',
        sub: s!.place,
        trailing: Text(rupees(who.fare), style: T.figure(26, color: context.c.ink)),
        tools: [PanelTool(Ic.nav, 'Directions', () => _directions(s.at, who.to)), ?chat],
        main: 'Drop off $name',
        onMain: () => _drop(who),
        then: then,
        onTrip: _openTrip,
      ),
      DriverStep.driveToEnd => StepPanel(
        id: 'end',
        plan: p,
        title: 'Drive to $end',
        sub: aboard.length == 1
            ? '${firstName(aboard.first.name)} is in the car'
            : 'All ${aboard.length} riders are in the car',
        trailing: Text(rupees(aboard.fold(0, (n, x) => n + x.fare)), style: T.figure(26, color: context.c.ink)),
        tools: [
          PanelTool(
            Ic.nav,
            'Directions',
            () => _directions(_stops.lastOrNull, (r.raw['destination'] ?? '').toString()),
          ),
          ?chat,
        ],
        main: 'We’re there',
        busy: _busy == 'finish',
        onMain: _finish,
        onTrip: _openTrip,
      ),
      DriverStep.finish => StepPanel(
        id: 'finish',
        plan: p,
        title: dropped.isEmpty ? 'Nobody left to drive' : 'That’s everyone',
        sub: dropped.isEmpty
            ? 'You can finish this ride'
            : '${dropped.length} rider${dropped.length == 1 ? '' : 's'} dropped off',
        below: dropped.isEmpty
            ? null
            : Row(
                children: [
                  Expanded(
                    child: Text('You collected', style: T.body.copyWith(color: context.c.sub)),
                  ),
                  Text(rupees(dropped.fold(0, (n, x) => n + x.fare)), style: T.figure(34, color: context.c.ink)),
                ],
              ),
        main: 'Finish ride',
        busy: _busy == 'finish',
        onMain: _finish,
        onTrip: _openTrip,
      ),
    };
  }

  Widget _riderPanel(RideView r) {
    final mine = r.rider(_me),
        driver = firstName(r.driverName),
        vehicle = r.vehicle == 'SUV' ? 'SUV' : r.vehicle.toLowerCase();
    return RiderPanel(
      id: '${mine.arrived}${mine.boarded}',
      title: mine.boarded ? 'To ${placeName(mine.to)}' : (mine.arrived ? '$driver is here' : '$driver is on the way'),
      sub: mine.boarded
          ? [
              placeDetail(mine.to).split(', ').first,
              if (mine.distance > 0) '${mine.distance.toStringAsFixed(1)} km',
            ].where((s) => s.isNotEmpty).join(', ')
          : (mine.arrived ? 'Look for the $vehicle at ${placeName(mine.from)}' : 'Wait at ${placeName(mine.from)}'),
      fare: mine.boarded ? mine.fare : null,
      driver: r.driverName,
      verified: r.driverVerified,
      vehicle: r.vehicle,
      note: mine.boarded || mine.arrived
          ? null
          : (_carAt == null ? 'Waiting for $driver’s location.' : 'Only $driver can see where you’re waiting.'),
      onChat: FeatureFlags.showChatButton ? _chat : null,
      main: mine.arrived && !mine.boarded ? 'I’m in the car' : null,
      busy: _busy == 'board',
      onMain: () => _board(mine),
    );
  }
}

class _LocationOff extends StatelessWidget {
  const _LocationOff({required this.driving, required this.onTap});
  final bool driving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    radius: 23,
    child: Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 12, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RIcon(Ic.warn, size: 18, color: context.c.bad, weight: 2.3),
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              driving ? 'Riders can’t see you. Turn on location' : 'Turn on location',
              style: T.of(14.5, 700, color: context.c.ink, height: 1.2),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Tells how tall its child became.
class _Sized extends SingleChildRenderObjectWidget {
  const _Sized({required this.onSize, required super.child});
  final ValueChanged<double> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSized(onSize);
  @override
  void updateRenderObject(BuildContext context, _RenderSized renderObject) => renderObject.onSize = onSize;
}

class _RenderSized extends RenderProxyBox {
  _RenderSized(this.onSize);
  ValueChanged<double> onSize;

  @override
  void performLayout() {
    super.performLayout();
    onSize(size.height);
  }
}
