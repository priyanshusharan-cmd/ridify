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
import 'live_panels.dart' show SeatsLine;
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

    final posted = next.where((r) => r.isDriver(myEmail)).toList();
    final waiting = next.where((r) => r.isRequested(myEmail)).toList();
    final booked = next.where((r) => !posted.contains(r) && !waiting.contains(r)).toList();
    var at = 0;
    final parts = <Widget>[
      for (final (title, list) in [
        ('Happening now', now),
        ('Posted by you', posted),
        ('Booked', booked),
        ('Waiting for a reply', waiting),
      ])
        if (list.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.only(top: at == 0 ? 0 : 10, bottom: 12),
            child: SectionTitle(title),
          ),
          for (final r in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Arrive.at(
                at++,
                child: identical(list, waiting)
                    ? _Asked(r, me: myEmail, onTap: () => open(r), onDone: onRefresh)
                    : _RideCard(r, me: myEmail, onTap: () => open(r)),
              ),
            ),
        ],
    ];

    return Column(
      children: [
        Expanded(
          child: RefreshPage(
            onRefresh: onRefresh,
            top: MediaQuery.paddingOf(context).top,
            slivers: [
              const SliverToBoxAdapter(child: BigTitle('Your rides')),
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
                  sliver: SliverList.list(children: parts),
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

/// One ride: when, from where to where, and who it is about.
class _RideCard extends StatelessWidget {
  const _RideCard(this.ride, {required this.me, required this.onTap});
  final RideView ride;
  final String me;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = ride, driving = r.isDriver(me), live = r.isLiveFor(me);
    final n = r.requests.length, taken = r.takenSeats, driver = r.driverName;
    final pill = live
        ? (r.finished ? const Pill('To pay', tone: Tone.bad) : const LivePill())
        : driving
        ? (n > 0 ? Pill('$n request${n == 1 ? '' : 's'}') : null)
        : const Pill('Booked', tone: Tone.good);
    return Pressable(
      onTap: onTap,
      radius: Corner.card,
      scale: .985,
      child: Container(
        padding: EdgeInsets.fromLTRB(17, 15, 17, driving ? 16 : 13),
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: BorderRadius.circular(Corner.card),
          border: Border.all(color: live ? c.ink : c.line, width: live ? 2 : 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: BigTime(r.leaves)),
                ?pill,
              ],
            ),
            const SizedBox(height: 11),
            TripLine(from: placeName(r.fromFor(me)), to: placeName(r.toFor(me)), gap: 5),
            const SizedBox(height: 14),
            const Line(),
            SizedBox(height: driving ? 14 : 12),
            Row(
              children: [
                Expanded(
                  child: driving
                      ? SeatsLine(filled: taken, total: r.totalSeats, text: '$taken of ${r.totalSeats} seats taken')
                      : Row(
                          children: [
                            Avatar(driver, size: 34),
                            const SizedBox(width: 11),
                            Flexible(
                              child: Text(
                                r.finished
                                    ? '${rupees(r.rider(me).fare)} to pay ${driver.split(' ').first}'
                                    : '$driver is driving',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: T.of(16.5, 600, color: c.ink),
                              ),
                            ),
                          ],
                        ),
                ),
                if (live || !driving) RIcon(Ic.right, size: 19, color: c.sub, weight: 2.2),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Live", with a dot that glows softly.
class LivePill extends StatefulWidget {
  const LivePill({super.key});
  @override
  State<LivePill> createState() => _LivePillState();
}

class _LivePillState extends State<LivePill> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));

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
  Widget build(BuildContext context) {
    final c = context.c, dot = BoxDecoration(shape: BoxShape.circle, color: c.go);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: c.goSoft, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 8,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                ScaleTransition(
                  scale: _run.drive(Tween(begin: 1.0, end: 2.6).chain(CurveTween(curve: Motion.out))),
                  child: FadeTransition(
                    opacity: _run.drive(Tween(begin: .5, end: 0.0)),
                    child: DecoratedBox(decoration: dot),
                  ),
                ),
                DecoratedBox(decoration: dot),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Text('Live', style: T.of(14, 700, color: c.go, height: 1.15)),
        ],
      ),
    );
  }
}

/// A seat you asked for: who has to answer, and a way out.
class _Asked extends StatefulWidget {
  const _Asked(this.ride, {required this.me, required this.onTap, required this.onDone});
  final RideView ride;
  final String me;
  final VoidCallback onTap;
  final Future<void> Function() onDone;
  @override
  State<_Asked> createState() => _AskedState();
}

class _AskedState extends State<_Asked> {
  bool _busy = false;

  Future<void> _cancel() async {
    final r = widget.ride;
    if (!await confirm(
          context,
          title: 'Cancel your request?',
          text: '${r.driverName.split(' ').first} won’t see it any more. You can ask again later.',
          yes: 'Cancel request',
          no: 'Keep waiting',
          danger: true,
        ) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await RideService.declineRider(r.id, widget.me);
      await widget.onDone();
      if (mounted) Toast.say(context, 'Request cancelled');
    } catch (e) {
      if (mounted) Toast.bad(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.ride, leaves = r.leaves, day = leaves == null ? '' : dayLabel(leaves);
    return RCard(
      onTap: widget.onTap,
      padding: const EdgeInsets.fromLTRB(13, 4, 13, 4),
      child: PersonRow(
        name: r.driverName,
        verified: r.driverVerified,
        avatar: 44,
        height: 66,
        detail: [
          'To ${placeName(r.toFor(widget.me))}',
          if (leaves != null) '${day == 'Today' ? '' : '$day '}${clockLabel(leaves)}',
        ].join(', '),
        trailing: RButton(
          'Cancel',
          look: Look.danger,
          height: 46,
          fontSize: 16,
          expand: false,
          busy: _busy,
          onTap: _cancel,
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
