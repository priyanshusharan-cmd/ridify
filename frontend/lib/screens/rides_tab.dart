import 'package:flutter/material.dart';
import '../core/ride_view.dart';
import '../services/ride_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/press.dart';
import '../ui/refresh.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import 'find_ride_screen.dart';
import 'live_tracking_screen.dart';
import 'offer_ride_screen.dart';
import 'requests_screen.dart';
import 'rider_completing_screen.dart';

/// Opens a ride at the step it has reached. A driver first answers requests;
/// everyone else goes straight to the ride.
Future<void> openRide(BuildContext context, RideView ride, {required String myName, required String myEmail}) {
  final driving = ride.isDriver(myEmail);
  return Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => !driving && (ride.finished || ride.dropped.contains(myEmail.toLowerCase().trim()))
          // Already there, still to pay
          ? RiderCompletingScreen(rideId: ride.id, myName: myName, myEmail: myEmail, initialRideData: ride.raw)
          : driving && ride.open
          ? RequestsScreen(ride: ride, myName: myName, myEmail: myEmail)
          : LiveTrackingScreen(isDriver: driving, rideId: ride.id, myName: myName, myEmail: myEmail, ride: ride.raw),
    ),
  );
}

/// Everything still ahead: what is happening now, then what comes next.
class RidesTab extends StatelessWidget {
  const RidesTab({
    super.key,
    required this.rides,
    required this.loaded,
    required this.myName,
    required this.myEmail,
    required this.onRefresh,
    required this.onGoHome,
  });

  final List<dynamic> rides;
  final bool loaded;
  final String myName, myEmail;
  final Future<void> Function() onRefresh;
  final VoidCallback onGoHome;

  @override
  Widget build(BuildContext context) {
    final far = DateTime(9999);
    final mine =
        rides.whereType<Map<String, dynamic>>().map(RideView.new).where((r) => r.isCurrentFor(myEmail)).toList()
          ..sort((a, b) => (a.leaves ?? far).compareTo(b.leaves ?? far));
    final now = mine.where((r) => r.isLiveFor(myEmail)).toList();
    final next = mine.where((r) => !r.isLiveFor(myEmail)).toList();

    Future<void> open(RideView r) async {
      if (r.isRequested(myEmail)) return _showPending(context, r);
      await openRide(context, r, myName: myName, myEmail: myEmail);
      onRefresh();
    }

    void go(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) => onRefresh());

    return Column(
      children: [
        Expanded(
          child: RefreshPage(
            onRefresh: onRefresh,
            top: MediaQuery.paddingOf(context).top,
            slivers: [
              const SliverToBoxAdapter(child: BigTitle('Rides')),
              if (mine.isEmpty && !loaded)
                const SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: kGutter),
                  sliver: SliverToBoxAdapter(child: _Loading()),
                )
              else if (mine.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Blank(
                      icon: Ic.car,
                      title: 'No rides yet',
                      text: 'Rides you book or offer will show up here.',
                      action: 'Find a ride',
                      onAction: () => go(FindRideScreen(userName: myName, userEmail: myEmail)),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 20),
                  sliver: SliverList.list(
                    children: [
                      for (final (i, r) in now.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Arrive.at(
                            i,
                            child: _Now(r, me: myEmail, onTap: () => open(r)),
                          ),
                        ),
                      if (next.isNotEmpty) ...[
                        if (now.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 14, bottom: 12),
                            child: SectionTitle('Coming up'),
                          ),
                        Arrive.at(
                          now.length,
                          child: RList(
                            children: [for (final r in next) _Next(r, me: myEmail, onTap: () => open(r))],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (mine.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter, 8, kGutter, 14),
            child: RButton(
              'Offer a ride',
              look: Look.quiet,
              height: 54,
              onTap: () => go(OfferRideScreen(userName: myName, userEmail: myEmail)),
            ),
          ),
      ],
    );
  }

  void _showPending(BuildContext context, RideView r) => showSheet<void>(
    context,
    builder: (_) => _Pending(r, me: myEmail, onDone: onRefresh),
  );
}

/// The ride happening now, in black.
class _Now extends StatelessWidget {
  const _Now(this.ride, {required this.me, required this.onTap});
  final RideView ride;
  final String me;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, driving = ride.isDriver(me);
    final aboard = ride.riders.length;
    final text = driving
        ? (aboard == 0 ? 'You’re driving' : 'You’re driving $aboard rider${aboard == 1 ? '' : 's'}')
        : ride.finished
        ? '${rupees(ride.rider(me).fare)} to pay ${ride.driverName.split(' ').first}'
        : '${ride.driverName.split(' ').first} is driving';
    return Pressable(
      onTap: onTap,
      radius: Corner.card,
      scale: .98,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(Corner.card)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Pulse(on: ride.started),
                const SizedBox(width: 9),
                Text(
                  ride.finished ? 'Ride finished' : 'Happening now',
                  style: T.of(15, 700, color: c.onAccent, height: 1.2),
                ),
              ],
            ),
            const SizedBox(height: 13),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'To ${placeName(ride.toFor(me))}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.of(28, 750, color: c.onAccent, height: 1.12, track: -.03),
                      ),
                      const SizedBox(height: 3),
                      Text(text, style: T.of(16, 550, color: c.onAccent)),
                    ],
                  ),
                ),
                RIcon(Ic.fwd, size: 24, color: c.onAccent, weight: 2.4),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A white dot that glows softly while a ride is on the road.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.on});
  final bool on;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.on && !Motion.calm(context) ? _run.repeat() : _run.stop();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 9,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ScaleTransition(
            scale: _run.drive(Tween(begin: 1.0, end: 2.6).chain(CurveTween(curve: Motion.out))),
            child: FadeTransition(
              opacity: _run.drive(Tween(begin: .55, end: 0.0)),
              child: const DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white),
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white),
          ),
        ),
      ],
    ),
  );
}

class _Next extends StatelessWidget {
  const _Next(this.ride, {required this.me, required this.onTap});
  final RideView ride;
  final String me;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, leaves = ride.leaves, driving = ride.isDriver(me);
    final n = ride.requests.length, riders = ride.riders.length;
    final pill = driving
        ? (n > 0
              ? Pill('$n request${n == 1 ? '' : 's'}', tone: Tone.dark)
              : riders > 0
              ? Pill('$riders rider${riders == 1 ? '' : 's'}')
              : null)
        : ride.isRequested(me)
        ? const Pill('Waiting')
        : const Pill('Booked', tone: Tone.good);
    return Pressable(
      onTap: onTap,
      scale: .985,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 84),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    leaves == null ? 'Soon' : clockLabel(leaves),
                    maxLines: 1,
                    style: T.of(17, 700, color: c.ink, height: 1.2, figures: true),
                  ),
                  if (leaves != null) Text(dayLabel(leaves), maxLines: 1, style: T.small.copyWith(color: c.sub)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    placeName(ride.toFor(me)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.of(18, 700, color: c.ink, height: 1.2),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    driving ? 'You’re driving' : 'With ${ride.driverName.split(' ').first}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.note.copyWith(color: c.sub),
                  ),
                ],
              ),
            ),
            if (pill != null) ...[const SizedBox(width: 8), pill],
            const SizedBox(width: 8),
            RIcon(Ic.right, size: 17, color: c.sub, weight: 2.2),
          ],
        ),
      ),
    );
  }
}

/// A seat you asked for and the driver has not answered yet.
class _Pending extends StatefulWidget {
  const _Pending(this.ride, {required this.me, required this.onDone});
  final RideView ride;
  final String me;
  final Future<void> Function() onDone;
  @override
  State<_Pending> createState() => _PendingState();
}

class _PendingState extends State<_Pending> {
  bool _busy = false;

  Future<void> _cancel() async {
    setState(() => _busy = true);
    try {
      await RideService.declineRider(widget.ride.id, widget.me);
      await widget.onDone();
      if (!mounted) return;
      Navigator.pop(context);
      Toast.say(context, 'Request cancelled');
    } catch (e) {
      if (mounted) Toast.bad(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = widget.ride, mine = r.rider(widget.me), leaves = r.leaves;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Waiting for ${r.driverName.split(' ').first}', style: T.heading.copyWith(color: c.ink)),
        const SizedBox(height: 6),
        Text('You’ll see it here as soon as they answer.', style: T.of(16, 450, color: c.sub)),
        const SizedBox(height: 18),
        RCard(
          child: Column(
            children: [
              TripLine(
                from: placeName(mine.from),
                to: placeName(mine.to),
                fromNote: leaves == null ? null : '${dayLabel(leaves)} at ${clockLabel(leaves)}',
                toNote: placeDetail(mine.to),
              ),
              const SizedBox(height: 14),
              const Line(),
              PersonRow(
                name: r.driverName,
                verified: r.driverVerified,
                detail: '${r.vehicle}, ${mine.seats} seat${mine.seats == 1 ? '' : 's'}',
                trailing: Text(rupees(mine.fare), style: T.figure(26, color: c.ink)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        RButton('Cancel request', look: Look.danger, busy: _busy, onTap: _cancel),
        const SizedBox(height: 10),
        RButton('Keep waiting', look: Look.outline, onTap: () => Navigator.pop(context)),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) => RList(
    children: [
      for (var i = 0; i < 3; i++)
        const SizedBox(
          height: 84,
          child: Row(
            children: [
              Bone(width: 60, height: 34),
              SizedBox(width: 24),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Bone(width: 150, height: 17), SizedBox(height: 8), Bone(width: 100, height: 13)],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
