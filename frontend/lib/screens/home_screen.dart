import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/ride_view.dart';
import '../core/socket_service.dart';
import '../core/utils.dart';
import '../main.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/ride_service.dart';
import '../services/token_service.dart';
import '../ui/controls.dart';
import '../ui/film.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/tokens.dart';
import 'driver_completing_screen.dart';
import 'home_tab.dart';
import 'profile_screen.dart';
import 'ride_history_screen.dart';
import 'rider_completing_screen.dart';
import 'rides_tab.dart';
import 'root_screen.dart';

/// The four tabs. Home is see-through, so the film shows behind it.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.account, required this.shift, this.late = Duration.zero});

  final Account account;
  final ValueNotifier<double> shift;

  /// How long to let the film move before the page arrives on top of it.
  final Duration late;

  /// Where the film ends on home: as low as the cards below it allow.
  static double cutFor(Size screen, EdgeInsets safe) {
    final top = screen.height - Tabs.heightFor(safe) - HomeTab.contentHeight;
    return top.clamp(safe.top + 150, screen.height * .5) + HomeTab.overlap;
  }

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  final _seen = <int>{0};
  List<dynamic> allRides = [];
  bool _loaded = false;
  bool _offline = false;
  Timer? _expirationTimer;
  Timer? _pollingTimer;

  final List<MapEntry<String, void Function(dynamic)>> _socketListeners = [];

  void _onSocket(String event, void Function(dynamic) handler) {
    SocketService().on(event, handler);
    _socketListeners.add(MapEntry(event, handler));
  }

  String get _me => widget.account.email;
  late String _verificationStatus = widget.account.verification;
  late String _userName = widget.account.name;
  late String _userAge = widget.account.age;

  // Tap Home three times and the car goes for a drive
  int _homeTaps = 0;
  DateTime _lastHomeTap = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _initSocket();
    fetchRides();
    _fetchProfile();
    // Rides change while we are cut off, so load them again on reconnect
    SocketService().addReconnectCallback(_onSocketReconnect);
    // Keeps "Today" and expired offers right as time passes
    _expirationTimer = Timer.periodic(const Duration(minutes: 1), (_) => mounted ? setState(() {}) : null);
    if (kIsWeb) _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) => mounted ? fetchRides() : null);
  }

  void _onSocketReconnect() {
    if (mounted) fetchRides();
  }

  void _celebrate() => MountainFilm.instance.during(Future<void>.delayed(const Duration(seconds: 2)));

  // ── Data fetching ──────────────────────────────────────────────────────────
  void _upsertRide(Map<String, dynamic> rideData) {
    if (!mounted) return;
    setState(() {
      final newList = List<dynamic>.from(allRides);
      final idx = newList.indexWhere((r) => r['_id'].toString() == rideData['_id'].toString());
      if (idx >= 0) {
        newList[idx] = rideData;
      } else {
        newList.add(rideData);
      }
      allRides = newList;
    });
  }

  Future<void> fetchRides() async {
    try {
      final rides = await RideService.getAllRides();
      if (mounted) {
        setState(() {
          allRides = rides;
          _loaded = true;
          _offline = false;
        });
      }
    } catch (e) {
      debugPrint('Rides did not load: $e');
      if (mounted) setState(() => _offline = true);
    }
  }

  Future<void> _fetchProfile() async {
    try {
      final profile = await AuthService.getProfile(_me);
      if (mounted) {
        setState(() {
          _userName = profile['name'] ?? _userName;
          _userAge = profile['age'] ?? '';
          _verificationStatus = profile['verificationStatus'] ?? 'none';
        });
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_name', _userName);
        await prefs.setString('user_age', _userAge);
        await prefs.setString('verification_status', _verificationStatus);
      }
    } catch (e) {
      debugPrint("Profile did not load: $e");
    }
  }

  Future<void> _initSocket() async {
    final accessToken = await TokenService.getAccessToken();
    if (accessToken == null || !mounted) return; // Not logged in

    final socketService = SocketService();
    socketService.onTokenRejected = ApiClient.renewAfterSocketRejection;
    socketService.registerUser(_me, accessToken); // Pass token

    // Helper to safely extract and deep-convert ride data from socket payloads
    Map<String, dynamic>? rideFromEvent(dynamic data) {
      if (data == null) return null;
      final map = SocketService.deepConvertMap(data);
      // Search-results view of a ride: it would hide that it is one of ours
      if (map['publicView'] == true) return null;
      if (map['ride'] != null) return SocketService.deepConvertMap(map['ride']);
      return null;
    }

    // Direct state updates — no re-fetch needed
    _onSocket('new_ride_request', (data) {
      final ride = rideFromEvent(data);
      if (ride != null) _upsertRide(ride);
    });
    _onSocket('all_rides_wiped', (_) {
      if (mounted) setState(() => allRides = []);
    });
    _onSocket('ride_accepted', (data) {
      final ride = rideFromEvent(data);
      if (ride != null) _upsertRide(ride);
    });
    _onSocket('ride_cancelled', (data) {
      final ride = rideFromEvent(data);
      if (ride != null) _upsertRide(ride);
      // Deleted by an admin: there is no ride left to show
      if (data is Map && data['adminDeleted'] == true) fetchRides();
    });
    // ride_updated: fired when ride state changes (e.g., after decline) — keeps driver's UI in sync
    _onSocket('ride_updated', (data) {
      final ride = rideFromEvent(data);
      if (ride != null) _upsertRide(ride);
    });
    _onSocket('driver_arrived', (data) {
      final ride = rideFromEvent(data);
      if (ride != null) _upsertRide(ride);
    });
    _onSocket('passenger_boarded', (data) {
      final ride = rideFromEvent(data);
      if (ride != null) _upsertRide(ride);
    });
    _onSocket('passenger_dropped', (data) {
      if (data != null) {
        final map = SocketService.deepConvertMap(data);
        final ride = map['ride'] != null ? SocketService.deepConvertMap(map['ride']) : null;
        if (ride != null) {
          _upsertRide(ride);
          final droppedUser = map['riderName']?.toString().toLowerCase().trim();
          final myEmailLower = _me.toLowerCase().trim();
          if (droppedUser == myEmailLower) {
            final rideId = ride['rideId'] ?? ride['_id'];
            if (rideId != null && !navigatedRides.contains(rideId)) {
              navigatedRides.add(rideId);
              if (navigatorKey.currentState != null) {
                final int fare = totalFareOf(
                  ride['riderDetails']?[myEmailLower],
                  fallback: (map['fare'] as num?)?.toInt() ?? 0,
                );
                navigatorKey.currentState!.push(
                  MaterialPageRoute(
                    builder: (_) => RiderCompletingScreen(
                      rideId: rideId,
                      myName: _userName,
                      myEmail: _me,
                      fareAmount: fare,
                      initialRideData: ride,
                    ),
                  ),
                );
              }
            }
          }
        }
      }
    });
    _onSocket('passenger_kicked', (data) {
      if (data != null) {
        final map = SocketService.deepConvertMap(data);
        final ride = map['ride'] != null ? SocketService.deepConvertMap(map['ride']) : null;
        if (ride != null) {
          _upsertRide(ride);
          final kickedUser = map['kickedUser']?.toString().toLowerCase().trim();
          final myEmailLower = _me.toLowerCase().trim();
          if (kickedUser == myEmailLower) {
            final rideId = ride['rideId'] ?? ride['_id'];
            if (rideId != null && !navigatedRides.contains(rideId)) {
              navigatedRides.add(rideId);
              final ctx = navigatorKey.currentContext;
              if (ctx != null) {
                Navigator.popUntil(ctx, (route) => route.isFirst);
                showSheet<void>(
                  ctx,
                  builder: (s) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('You’re no longer on this ride', style: T.heading.copyWith(color: s.c.ink)),
                      const SizedBox(height: 8),
                      Text(
                        'The driver removed you from it. You can look for another ride any time.',
                        style: T.of(16, 450, color: s.c.sub, height: 1.4),
                      ),
                      const SizedBox(height: 22),
                      RButton('OK', onTap: () => Navigator.pop(s)),
                    ],
                  ),
                );
              }
            }
          }
        }
      }
    });
    _onSocket('passenger_paid', (data) {
      final ride = rideFromEvent(data);
      if (ride != null) _upsertRide(ride);
    });
    _onSocket('ride_started', (data) {
      final ride = rideFromEvent(data);
      if (ride != null) _upsertRide(ride);
    });

    _onSocket('ride_ended', (data) {
      if (data != null) {
        final map = SocketService.deepConvertMap(data);
        final ride = rideFromEvent(data);
        if (map['publicView'] == true) return;
        if (ride != null) {
          _upsertRide(ride);
          final driverEmail = ride['riderEmail']?.toString().toLowerCase().trim();
          final myEmailLower = _me.toLowerCase().trim();

          final rideId = ride['rideId'] ?? ride['_id'];
          if (rideId != null && !navigatedRides.contains(rideId)) {
            if (driverEmail == myEmailLower) {
              navigatedRides.add(rideId);
              if (navigatorKey.currentState != null) {
                navigatorKey.currentState!.pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => DriverCompletingScreen(rideId: rideId, initialRideData: ride),
                  ),
                  (route) => route.isFirst,
                );
              }
            } else {
              // Check if I was a passenger
              final List<String> passengers =
                  (ride['passengers'] as List?)?.map((e) => e.toString().toLowerCase().trim()).toList() ?? [];
              final List<String> dropped =
                  (ride['droppedPassengers'] as List?)?.map((e) => e.toString().toLowerCase().trim()).toList() ?? [];

              if (passengers.contains(myEmailLower) || dropped.contains(myEmailLower)) {
                navigatedRides.add(rideId);
                if (navigatorKey.currentState != null) {
                  final riderDetails = ride['riderDetails'] as Map?;
                  final uemailDot = myEmailLower.replaceAll('.', '_dot_');
                  final details = riderDetails?[myEmailLower] ?? riderDetails?[uemailDot];
                  final int fare = totalFareOf(details, fallback: (ride['fare'] as num?)?.toInt() ?? 0);

                  navigatorKey.currentState!.pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => RiderCompletingScreen(
                        rideId: rideId,
                        myName: _userName,
                        myEmail: _me,
                        fareAmount: fare,
                        initialRideData: ride,
                      ),
                    ),
                    (route) => route.isFirst,
                  );
                }
              }
            }
          }
        }
      }
      fetchRides();
    });

    _onSocket('database_wiped', (data) {
      if (mounted) {
        String? excludedEmail;
        if (data is Map) {
          excludedEmail = data['excludedEmail']?.toString().toLowerCase().trim();
        } else if (data is List && data.isNotEmpty && data.first is Map) {
          excludedEmail = data.first['excludedEmail']?.toString().toLowerCase().trim();
        }

        final myEmailLower = _me.toLowerCase().trim();

        if (excludedEmail != null && myEmailLower == excludedEmail) {
          // If we are the admin, just clear rides from the local list but stay on current screen
          setState(() => allRides = []);
        } else {
          TokenService.clearTokens().then((_) => RootScreen.signedOut());
        }
      }
    });
  }

  @override
  void dispose() {
    // Clean up only our own listeners
    final socket = SocketService();
    for (final entry in _socketListeners) {
      socket.off(entry.key, entry.value);
    }
    _socketListeners.clear();
    socket.removeReconnectCallback(_onSocketReconnect);
    _expirationTimer?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _openTab(int i) {
    if (i == _tab) {
      if (i != 0) return;
      final now = DateTime.now();
      _homeTaps = now.difference(_lastHomeTap).inMilliseconds < 500 ? _homeTaps + 1 : 1;
      _lastHomeTap = now;
      if (_homeTaps >= 3) {
        _homeTaps = 0;
        HapticFeedback.lightImpact();
        _celebrate();
      }
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _tab = i;
      _seen.add(i);
    });
    MountainFilm.instance.covered = i != 0;
  }

  int get _waiting => allRides
      .whereType<Map<String, dynamic>>()
      .map(RideView.new)
      .where((r) => r.isDriver(_me) && !r.cancelled && !r.finished && !r.expired)
      .fold(0, (n, r) => n + r.requests.length);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget Function()>[
      () => HomeTab(
        name: _userName,
        email: _me,
        rides: allRides,
        loaded: _loaded,
        offline: _offline,
        late: widget.late,
        shift: widget.shift,
        onRefresh: fetchRides,
        onPosted: _celebrate,
        onTab: _openTab,
      ),
      () => RidesTab(
        rides: allRides,
        loaded: _loaded,
        myName: _userName,
        myEmail: _me,
        onRefresh: fetchRides,
        onGoHome: () => _openTab(0),
      ),
      () => RideHistoryScreen(userName: _userName, userEmail: _me, allRides: allRides, onRefresh: fetchRides),
      () => ProfileScreen(
        userName: _userName,
        userAge: _userAge,
        userEmail: _me,
        isAdmin: widget.account.isAdmin,
        verificationStatus: _verificationStatus,
        onVerificationStatusChanged: (status) => mounted ? setState(() => _verificationStatus = status) : null,
        onProfileChanged: _fetchProfile,
      ),
    ];

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (done, _) => done ? null : _openTab(0),
      child: Column(
        children: [
          Expanded(
            child: _TabStack(
              at: _tab,
              pages: {
                for (var i = 0; i < pages.length; i++)
                  if (_seen.contains(i)) i: pages[i](),
              },
            ),
          ),
          Arrive(
            delay: widget.late + const Duration(milliseconds: 120),
            from: 24,
            child: Tabs(at: _tab, waiting: _waiting, onTap: _openTab),
          ),
        ],
      ),
    );
  }
}

/// The tabs, each keeping its place while hidden.
///
/// A change is one page fading over the other, never both half see-through:
/// the mountains lie behind everything and would flash up in between. Home has
/// no background of its own, so on the way there the other page fades away.
class _TabStack extends StatefulWidget {
  const _TabStack({required this.at, required this.pages});
  final int at;
  final Map<int, Widget> pages;

  @override
  State<_TabStack> createState() => _TabStackState();
}

class _TabStackState extends State<_TabStack> with SingleTickerProviderStateMixin {
  late final AnimationController _run;
  late final CurvedAnimation _in;
  late final Animation<double> _out;

  /// The page being left, until the change is over.
  int? _from;

  @override
  void initState() {
    super.initState();
    _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 200), value: 1)
      ..addStatusListener((s) => s.isCompleted && _from != null ? setState(() => _from = null) : null);
    _in = CurvedAnimation(parent: _run, curve: Curves.easeOut);
    _out = ReverseAnimation(_in);
  }

  @override
  void didUpdateWidget(_TabStack old) {
    super.didUpdateWidget(old);
    if (old.at == widget.at) return;
    _from = old.at;
    _run.forward(from: 0);
  }

  @override
  void dispose() {
    _in.dispose();
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final at = widget.at, from = _from, top = from != null && at == 0 ? from : at;
    // The page that fades is always the upper one
    final order = widget.pages.keys.toList()..sort((a, b) => (a == top ? 1 : 0) - (b == top ? 1 : 0));
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final i in order)
          Offstage(
            key: ValueKey(i),
            offstage: i != at && i != from,
            child: TickerMode(
              enabled: i == at,
              child: IgnorePointer(
                ignoring: i != at,
                child: ExcludeFocus(
                  excluding: i != at,
                  child: FadeTransition(
                    opacity: from == null || i != top ? const AlwaysStoppedAnimation(1) : (i == at ? _in : _out),
                    child: i == 0
                        ? widget.pages[i]
                        // A screen reader shouldn't find the mountains behind it
                        : BlockSemantics(
                            blocking: i == at,
                            child: ColoredBox(color: context.c.bg, child: widget.pages[i]),
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class Tabs extends StatelessWidget {
  const Tabs({super.key, required this.at, required this.waiting, required this.onTap});
  final int at, waiting;
  final ValueChanged<int> onTap;

  static double heightFor(EdgeInsets safe) => 63 + (safe.bottom > 0 ? safe.bottom - 4 : 10);

  static const _items = [(Ic.home, 'Home'), (Ic.car, 'Rides'), (Ic.receipt, 'History'), (Ic.user, 'Account')];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: heightFor(MediaQuery.viewPaddingOf(context)),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
      alignment: Alignment.topCenter,
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (final (i, (icon, name)) in _items.indexed)
            Expanded(
              child: Pressable(
                onTap: () => onTap(i),
                selected: i == at,
                scale: .92,
                label: i == 1 && waiting > 0 ? '$name, $waiting waiting' : name,
                child: SizedBox(
                  height: 56,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          TweenAnimationBuilder<Color?>(
                            tween: ColorTween(end: i == at ? c.ink : c.sub),
                            duration: Motion.fast,
                            builder: (_, tint, _) => RIcon(icon, size: 23, color: tint, weight: i == at ? 2.2 : 1.8),
                          ),
                          if (i == 1)
                            Positioned(
                              top: -5,
                              right: -12,
                              child: AnimatedScale(
                                scale: waiting > 0 ? 1 : 0,
                                duration: Motion.fast,
                                curve: Motion.out,
                                child: CountDot(waiting < 1 ? 1 : waiting),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        name,
                        textScaler: TextScaler.noScaling,
                        style: T.of(13, i == at ? 700 : 600, color: i == at ? c.ink : c.sub, height: 1.1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
