import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/ride_view.dart';
import '../core/socket_service.dart';
import '../services/ride_service.dart';
import '../ui/controls.dart';
import '../ui/icons.dart';
import '../ui/motion.dart';
import '../ui/pieces.dart';
import '../ui/refresh.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import 'live_tracking_screen.dart';

/// The driver's first step: who wants to join, and who already has a seat.
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key, required this.ride, required this.myName, required this.myEmail});
  final RideView ride;
  final String myName, myEmail;

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  late RideView _ride = widget.ride;
  final _accepting = <String>{}, _declining = <String>{};
  bool _cancelling = false;

  static const _events = ['new_ride_request', 'ride_accepted', 'ride_updated', 'ride_cancelled', 'passenger_kicked'];
  final _heard = <MapEntry<String, void Function(dynamic)>>[];

  @override
  void initState() {
    super.initState();
    for (final e in _events) {
      void hear(dynamic data) {
        final map = SocketService.deepConvertMap(data);
        if (!mounted || map['publicView'] == true || map['ride'] is! Map) return;
        final ride = RideView(SocketService.deepConvertMap(map['ride']));
        if (ride.id == _ride.id) setState(() => _ride = ride);
      }

      SocketService().on(e, hear);
      _heard.add(MapEntry(e, hear));
    }
    SocketService().addReconnectCallback(_load);
    _load();
  }

  @override
  void dispose() {
    for (final h in _heard) {
      SocketService().off(h.key, h.value);
    }
    SocketService().removeReconnectCallback(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final fresh = RideView(await RideService.getRideById(_ride.id));
      if (mounted) setState(() => _ride = fresh);
    } catch (e) {
      debugPrint('Ride did not load: $e'); // what we have is still shown
    }
  }

  Future<void> _answer(String email, bool yes) async {
    final busy = yes ? _accepting : _declining;
    if (_accepting.contains(email) || _declining.contains(email)) return;
    setState(() => busy.add(email));
    try {
      yes ? await RideService.acceptRider(_ride.id, email) : await RideService.declineRider(_ride.id, email);
      if (yes) HapticFeedback.lightImpact();
      await _load();
    } catch (e) {
      if (mounted) Toast.bad(context, e.toString());
    } finally {
      if (mounted) setState(() => busy.remove(email));
    }
  }

  Future<void> _more() async {
    final joined = _ride.riders.isNotEmpty;
    final cancel = await showSheet<bool>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(joined ? 'This ride has riders' : 'Cancel this ride?', style: T.heading.copyWith(color: ctx.c.ink)),
          const SizedBox(height: 8),
          Text(
            joined
                ? 'You can’t cancel while someone has a seat. Remove your riders first, on the next screen.'
                : 'It disappears for everyone, and people who asked to join are told.',
            style: T.of(16, 450, color: ctx.c.sub, height: 1.4),
          ),
          const SizedBox(height: 22),
          if (!joined) ...[
            RButton('Cancel ride', look: Look.danger, onTap: () => Navigator.pop(ctx, true)),
            const SizedBox(height: 10),
          ],
          RButton('Keep it', look: joined ? Look.main : Look.outline, onTap: () => Navigator.pop(ctx)),
        ],
      ),
    );
    if (cancel != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await RideService.cancelRide(_ride.id, callerEmail: widget.myEmail);
      if (!mounted) return;
      Navigator.pop(context);
      Toast.say(context, 'Ride cancelled');
    } catch (e) {
      if (mounted) Toast.bad(context, e.toString());
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, r = _ride, leaves = r.leaves;
    final asking = r.requests, riding = r.riders;
    final when = leaves == null ? '' : '${dayLabel(leaves)} at ${clockLabel(leaves)}, ';
    return Scaffold(
      body: Column(
        children: [
          TopBar(
            title: '',
            trailing: _cancelling
                ? const Dots()
                : RoundButton(Ic.more, label: 'More, including cancel ride', onTap: _more),
          ),
          Expanded(
            child: RefreshPage(
              onRefresh: _load,
              what: 'requests',
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  sliver: SliverList.list(
                    children: [
                      Text('To ${placeName(r.toFor(widget.myEmail))}', style: T.title.copyWith(color: c.ink)),
                      const SizedBox(height: 6),
                      Text('$when${rupees(r.fare)} a seat', style: T.body.copyWith(color: c.sub)),
                      const SizedBox(height: 2),
                      Text('From ${placeName(r.fromFor(widget.myEmail))}', style: T.body.copyWith(color: c.sub)),
                    ],
                  ),
                ),
                if (asking.isEmpty && riding.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Blank(
                        icon: Ic.users,
                        title: 'No requests yet',
                        text: 'People going your way will show up here. You can close this and carry on.',
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 16),
                    sliver: SliverList.list(
                      children: [
                        AnimatedSize(
                          duration: Motion.base,
                          curve: Motion.out,
                          alignment: Alignment.topCenter,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (asking.isNotEmpty) ...[
                                SectionTitle(
                                  asking.length == 1
                                      ? '1 person wants to join'
                                      : '${asking.length} people want to join',
                                ),
                                const SizedBox(height: 12),
                                for (final e in asking)
                                  Padding(
                                    key: ValueKey(e),
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _Ask(
                                      r.rider(e),
                                      full: r.freeSeats < r.seatsOf(e),
                                      accepting: _accepting.contains(e),
                                      declining: _declining.contains(e),
                                      onAnswer: (yes) => _answer(e, yes),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                              ],
                              if (riding.isNotEmpty) ...[
                                SectionTitle(
                                  'Riding with you',
                                  trailing: Text(
                                    '${r.takenSeats} of ${r.totalSeats} seats',
                                    style: T.note.copyWith(color: c.sub),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                RList(
                                  children: [
                                    for (final p in riding)
                                      PersonRow(
                                        name: p.name,
                                        verified: p.verified,
                                        detail: '${placeName(p.from)} to ${placeName(p.to)}',
                                        trailing: Text(rupees(p.fare), style: T.figure(22, color: c.ink)),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          AnimatedSize(
            duration: Motion.base,
            curve: Motion.out,
            child: riding.isEmpty
                ? const SizedBox(width: double.infinity)
                : Foot(
                    child: RButton(
                      'Get ready to go',
                      look: asking.isEmpty ? Look.main : Look.quiet,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LiveTrackingScreen(
                            isDriver: true,
                            rideId: r.id,
                            myName: widget.myName,
                            myEmail: widget.myEmail,
                            ride: _ride.raw,
                          ),
                        ),
                      ).then((_) => _load()),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// One person asking for a seat.
class _Ask extends StatelessWidget {
  const _Ask(this.who, {required this.full, required this.accepting, required this.declining, required this.onAnswer});
  final Rider who;
  final bool full, accepting, declining;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return RCard(
      padding: const EdgeInsets.fromLTRB(16, 6, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonRow(
            name: who.name,
            verified: who.verified,
            detail:
                '${who.seats} seat${who.seats == 1 ? '' : 's'}${who.distance > 0 ? ', ${who.distance.toStringAsFixed(1)} km' : ''}',
            trailing: Text(rupees(who.fare), style: T.figure(28, color: c.ink)),
          ),
          TripLine(from: placeName(who.from), to: placeName(who.to), size: 16, gap: 9),
          if (full) ...[
            const SizedBox(height: 12),
            Text('Not enough seats left for this request.', style: T.note.copyWith(color: c.bad)),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: RButton(
                  'Decline',
                  look: Look.outline,
                  height: 50,
                  busy: declining,
                  onTap: accepting ? null : () => onAnswer(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: RButton(
                  'Accept',
                  height: 50,
                  busy: accepting,
                  onTap: declining || full ? null : () => onAnswer(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
