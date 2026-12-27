import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/place.dart';
import '../core/past_ride.dart';
import '../core/ride_view.dart';
import '../ui/controls.dart';
import '../ui/film.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/refresh.dart';
import '../ui/tokens.dart';
import '../ui/when_sheet.dart';
import 'place_search_screen.dart';
import 'find_ride_screen.dart';
import 'home_screen.dart';
import 'offer_ride_screen.dart';
import 'rides_tab.dart';

/// Home. One question on top, the next ride under it, and the road above.
///
/// Pull down and the road follows the finger; let go and the car sets off
/// while the app looks for news.
class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.name,
    required this.email,
    required this.rides,
    required this.loaded,
    required this.offline,
    required this.late,
    required this.shift,
    required this.onRefresh,
    required this.onPosted,
    required this.onTab,
  });

  final String name, email;
  final List<dynamic> rides;
  final bool loaded, offline;
  final Duration late;
  final ValueNotifier<double> shift;
  final Future<void> Function() onRefresh;
  final VoidCallback onPosted;
  final ValueChanged<int> onTab;

  /// How far the first card reaches up over the film.
  static const overlap = 61.0;

  /// Room the cards need above the tabs on a phone at normal text size.
  static const contentHeight = 396.0;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _scroll = ScrollController();
  final _pull = PullState();
  final _tip = ValueNotifier<(String, double)>(('Pull to refresh', 0));
  String? _news;
  Timer? _newsGone;

  /// How far down the cards wait while refreshing.
  static const _room = 60.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_moved);
    _pull.drop.addListener(_moved);
    _pull.stage.addListener(_tell);
  }

  void _moved() {
    final o = _scroll.hasClients ? math.max(0.0, _scroll.offset) : 0.0;
    // The road is further away than the cards, so it follows more slowly
    widget.shift.value = _pull.drop.value * .6 - o;
    _tell();
  }

  void _tell() {
    final stage = _pull.stage.value;
    final held = stage == PullStage.ready || stage == PullStage.working;
    final text =
        _news ??
        switch (stage) {
          PullStage.ready => 'Let go to refresh',
          PullStage.working => 'Checking for rides',
          _ => 'Pull to refresh',
        };
    final closing = stage == PullStage.done || stage == PullStage.failed;
    _tip.value = (text, held || _news != null ? 1 : (closing ? 0 : ((_pull.drop.value - 22) / 34).clamp(0, 1)));
  }

  Future<bool> _refresh() async {
    final before = _waiting;
    final ok = await MountainFilm.instance.during(refreshNicely(widget.onRefresh));
    if (!mounted) return ok;
    final more = _waiting - before;
    _news = widget.offline || !ok
        ? 'Couldn’t refresh. Try again.'
        : (more > 0 ? '$more new request${more == 1 ? '' : 's'}' : 'You’re up to date');
    // Stays to be read while the cards are already back in place
    _newsGone?.cancel();
    _newsGone = Timer(const Duration(milliseconds: 1500), () {
      _news = null;
      if (mounted) _tell();
    });
    _tell();
    return ok;
  }

  Iterable<RideView> get _mine =>
      widget.rides.whereType<Map<String, dynamic>>().map(RideView.new).where((r) => r.isCurrentFor(widget.email));
  int get _waiting => _mine.where((r) => r.isDriver(widget.email)).fold(0, (n, r) => n + r.requests.length);

  /// On the road first, then whichever leaves soonest.
  RideView? get _next {
    final all = _mine.toList();
    if (all.isEmpty) return null;
    final far = DateTime(9999);
    all.sort((a, b) {
      final la = a.isLiveFor(widget.email), lb = b.isLiveFor(widget.email);
      if (la != lb) return la ? -1 : 1;
      return (a.leaves ?? far).compareTo(b.leaves ?? far);
    });
    return all.first;
  }

  (double, double) get _money {
    var earned = 0.0, spent = 0.0;
    // The same sums as in History, so the two never disagree
    for (final p in PastRide.all(widget.rides, widget.email)) {
      p.drove ? earned += p.money : spent += p.money;
    }
    return (earned, spent);
  }

  /// Straight to typing where; the rest of the form follows with it filled in.
  void _find() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => PlaceSearchScreen(
        hint: 'Where to?',
        pin: 'drop',
        onPicked: (to) => _form(to: to, replace: true),
      ),
    ),
  );

  Future<void> _when() async {
    final l = await askWhen(context, null, clock: false);
    if (l != null && mounted) _form(leave: l.at);
  }

  void _form({Place? to, DateTime? leave, bool replace = false}) {
    final route = MaterialPageRoute<void>(
      builder: (_) => FindRideScreen(userName: widget.name, userEmail: widget.email, to: to, leave: leave),
    );
    replace ? Navigator.pushReplacement(context, route) : Navigator.push(context, route);
    route.popped.then((_) => mounted ? widget.onRefresh() : null);
  }

  void _offer() =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OfferRideScreen(userName: widget.name, userEmail: widget.email),
        ),
      ).then((result) {
        if (result == 'ride_posted') widget.onPosted();
        widget.onRefresh();
      });

  void _openNext(RideView r) {
    if (r.isRequested(widget.email)) return widget.onTab(1);
    openRide(context, r, myName: widget.name, myEmail: widget.email).then((_) => widget.onRefresh());
  }

  @override
  void dispose() {
    _newsGone?.cancel();
    _scroll.dispose();
    _pull.dispose();
    _tip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context), safe = MediaQuery.viewPaddingOf(context);
    final top = HomeScreen.cutFor(screen, safe) - HomeTab.overlap;
    final next = _next;
    final (earned, spent) = _money;
    final lost = widget.offline && !widget.loaded;

    final cards = <Widget>[
      _Where(onTap: _find, onWhen: _when),
      if (lost)
        _NoInternet(onRetry: _refresh)
      else if (next != null)
        _NextRide(next, me: widget.email, onTap: () => _openNext(next))
      else if (!widget.loaded)
        const _Waiting(),
      if (!lost) next == null && widget.loaded ? _OfferLarge(onTap: _offer) : _Offer(onTap: _offer),
      if (!lost && widget.loaded)
        earned + spent > 0
            ? _Money(earned: earned, spent: spent, onTap: () => widget.onTab(2))
            : next == null
            ? Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
                child: Text('Rides you book or offer will show up here.', style: T.note.copyWith(color: context.c.sub)),
              )
            : const SizedBox.shrink(),
    ];

    return Stack(
      children: [
        Positioned.fill(
          child: PullArea(
            controller: _scroll,
            state: _pull,
            room: _room,
            trigger: 76,
            onRefresh: _refresh,
            behind: (_, _) => const SizedBox.shrink(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, top, 16, 14),
                sliver: SliverList.list(
                  children: [
                    for (final (i, w) in cards.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Arrive(
                          delay: widget.late + Duration(milliseconds: const [0, 60, 105, 140][math.min(i, 3)]),
                          from: 26,
                          child: w,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: safe.top + 70,
          child: IgnorePointer(
            child: ValueListenableBuilder(
              valueListenable: _tip,
              builder: (context, tip, _) => AnimatedOpacity(
                opacity: tip.$2,
                duration: const Duration(milliseconds: 90),
                child: Center(
                  child: AnimatedSize(
                    duration: Motion.fast,
                    curve: Motion.out,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(color: context.c.ink, borderRadius: BorderRadius.circular(20)),
                      child: Semantics(
                        liveRegion: tip.$2 > 0,
                        child: Text(tip.$1, style: T.of(15, 700, color: context.c.bg, height: 1.2)),
                      ),
                    ),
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

class _Where extends StatelessWidget {
  const _Where({required this.onTap, required this.onWhen});
  final VoidCallback onTap, onWhen;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // Two buttons side by side, so a screen reader finds both
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        Pressable(
          onTap: onTap,
          label: 'Where to? Find a ride',
          radius: Corner.card,
          child: Container(
            height: 70,
            padding: const EdgeInsets.only(left: 19, right: 13),
            decoration: BoxDecoration(
              color: c.bg,
              borderRadius: BorderRadius.circular(Corner.card),
              boxShadow: const [
                BoxShadow(color: Color(0x1A000000), blurRadius: 2, offset: Offset(0, 1)),
                BoxShadow(color: Color(0x21000000), blurRadius: 26, offset: Offset(0, 8)),
              ],
            ),
            child: Row(
              children: [
                RIcon(Ic.search, size: 25, color: c.ink, weight: 2.5),
                const SizedBox(width: 13),
                Expanded(
                  child: Text('Where to?', style: T.of(23, 750, color: c.ink, height: 1.2, track: -.02)),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 13),
          child: Pressable(
            onTap: onWhen,
            label: 'Today, change the day',
            radius: 22,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(22)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RIcon(Ic.clock, size: 17, color: c.ink, weight: 2.3),
                  const SizedBox(width: 6),
                  Text('Today', style: T.of(15, 700, color: c.ink, height: 1.2)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The ride that matters most right now, in black so it can't be missed.
class _NextRide extends StatelessWidget {
  const _NextRide(this.ride, {required this.me, required this.onTap});
  final RideView ride;
  final String me;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final driving = ride.isDriver(me), live = ride.isLiveFor(me);
    final leaves = ride.leaves;
    final when = live
        ? (ride.finished ? 'Ride finished' : 'Happening now')
        : (leaves == null ? 'Coming up' : '${dayLabel(leaves)} at ${clockLabel(leaves)}');
    final (List<String> faces, String text) = switch (null) {
      _ when driving && ride.requests.isNotEmpty => (
        [for (final e in ride.requests) ride.rider(e).name],
        ride.requests.length == 1
            ? '${ride.rider(ride.requests.first).name.split(' ').first} wants to join'
            : '${ride.requests.length} people want to join',
      ),
      _ when driving && ride.riders.isNotEmpty => (
        [for (final r in ride.riders) r.name],
        ride.riders.length == 1
            ? '${ride.riders.first.name.split(' ').first} is riding with you'
            : '${ride.riders.length} riders with you',
      ),
      _ when driving => (const [], 'No requests yet'),
      _ when ride.isRequested(me) => ([ride.driverName], 'Waiting for ${ride.driverName.split(' ').first} to accept'),
      _ when ride.finished => (
        [ride.driverName],
        '${rupees(ride.rider(me).fare)} to pay ${ride.driverName.split(' ').first}',
      ),
      _ => ([ride.driverName], '${ride.driverName.split(' ').first} is driving'),
    };
    return Pressable(
      onTap: onTap,
      radius: Corner.card,
      scale: .98,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 15),
        decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(Corner.card)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(when, style: T.of(15, 600, color: c.onAccent)),
                      const SizedBox(height: 3),
                      Text(
                        'To ${placeName(ride.toFor(me))}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.of(28, 750, color: c.onAccent, height: 1.12, track: -.03),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                RIcon(Ic.fwd, size: 24, color: c.onAccent, weight: 2.4),
              ],
            ),
            const SizedBox(height: 13),
            const Line(color: Color(0xFF3A3A3A)),
            const SizedBox(height: 13),
            Row(
              children: [
                if (faces.isNotEmpty) ...[
                  SizedBox(
                    width: 28 + 19.0 * (math.min(faces.length, 3) - 1),
                    height: 28,
                    child: Stack(
                      children: [
                        for (final (i, n) in faces.take(3).indexed)
                          Positioned(
                            left: 19.0 * i,
                            child: Avatar(n, size: 28, ring: c.accent, onDark: true),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                ] else
                  const SizedBox(height: 28),
                Expanded(
                  child: Swap(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      text,
                      key: ValueKey(text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.of(16, 600, color: c.onAccent),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();
  @override
  Widget build(BuildContext context) => Container(
    height: 143,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: context.c.soft, borderRadius: BorderRadius.circular(Corner.card)),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Bone(width: 120, height: 15),
        SizedBox(height: 12),
        Bone(width: 210, height: 26),
        Spacer(),
        Bone(width: 160, height: 16),
      ],
    ),
  );
}

class _Offer extends StatelessWidget {
  const _Offer({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      radius: Corner.card,
      child: Container(
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.only(left: 18, right: 6),
        decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(Corner.card)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Offer a ride', style: T.of(20, 750, color: c.ink, height: 1.2, track: -.015)),
                  const SizedBox(height: 2),
                  Text('Share your empty seats', style: T.note.copyWith(color: c.sub)),
                ],
              ),
            ),
            Image.asset('assets/cars/suv.webp', width: 132, cacheWidth: 528, excludeFromSemantics: true),
          ],
        ),
      ),
    );
  }
}

/// Before the first ride there is room to say what offering is about.
class _OfferLarge extends StatelessWidget {
  const _OfferLarge({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      radius: Corner.card,
      scale: .98,
      child: Container(
        height: 236,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(Corner.card)),
        child: Stack(
          children: [
            Positioned(
              right: -4,
              bottom: 2,
              child: Image.asset('assets/cars/suv.webp', width: 200, cacheWidth: 784, excludeFromSemantics: true),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Offer a ride', style: T.of(24, 750, color: c.ink, height: 1.2, track: -.02)),
                  const SizedBox(height: 5),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: Text(
                      'Driving somewhere? Share your empty seats and split the cost.',
                      style: T.of(16, 450, color: c.sub, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Money extends StatelessWidget {
  const _Money({required this.earned, required this.spent, required this.onTap});
  final double earned, spent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget pair(String a, double b) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(a, style: T.note.copyWith(color: c.sub)),
        const SizedBox(width: 7),
        Text(rupees(b), style: T.of(16, 700, color: c.ink, figures: true)),
      ],
    );
    return Pressable(
      onTap: onTap,
      label: 'Earned ${earned.round()} rupees, spent ${spent.round()} rupees. Open history',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              Expanded(child: Wrap(spacing: 18, children: [pair('Earned', earned), pair('Spent', spent)])),
              RIcon(Ic.right, size: 17, color: c.sub, weight: 2.2),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoInternet extends StatefulWidget {
  const _NoInternet({required this.onRetry});
  final Future<void> Function() onRetry;
  @override
  State<_NoInternet> createState() => _NoInternetState();
}

class _NoInternetState extends State<_NoInternet> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(Corner.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Can’t reach Ridify', style: T.of(24, 750, color: c.ink, height: 1.2, track: -.02)),
          const SizedBox(height: 5),
          Text(
            'Your rides didn’t load. Check your connection and try again. The server can take a minute to wake up.',
            style: T.of(16, 450, color: c.sub, height: 1.35),
          ),
          const SizedBox(height: 16),
          RButton(
            'Try again',
            height: 54,
            busy: _busy,
            onTap: () async {
              setState(() => _busy = true);
              await widget.onRetry();
              if (mounted) setState(() => _busy = false);
            },
          ),
        ],
      ),
    );
  }
}
