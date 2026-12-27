import 'package:flutter/material.dart';
import '../core/ride_view.dart';
import '../core/socket_service.dart';
import '../services/ride_service.dart';
import '../ui/controls.dart';
import '../ui/pieces.dart';
import '../ui/toast.dart';
import '../ui/tokens.dart';
import 'done_page.dart';
import 'live_panels.dart' show RideFailed, RideLoading, firstName;

/// The rider is there: what to pay, and saying it is paid.
class RiderCompletingScreen extends StatefulWidget {
  const RiderCompletingScreen({
    super.key,
    required this.rideId,
    this.myName = '',
    required this.myEmail,
    this.fareAmount = 0,
    this.initialRideData,
  });
  final String rideId, myName, myEmail;

  /// Used when the ride itself doesn't say.
  final int fareAmount;
  final Map<String, dynamic>? initialRideData;

  @override
  State<RiderCompletingScreen> createState() => _RiderCompletingScreenState();
}

class _RiderCompletingScreenState extends State<RiderCompletingScreen> {
  late RideView? _ride = widget.initialRideData == null ? null : RideView(widget.initialRideData!);
  bool _failed = false, _paying = false;

  @override
  void initState() {
    super.initState();
    SocketService().joinRide(widget.rideId);
    _load();
  }

  @override
  void dispose() {
    SocketService().leaveRide(widget.rideId);
    super.dispose();
  }

  /// Also when something is known already: the times come with the fresh ride.
  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final r = RideView(await RideService.getRideById(widget.rideId));
      if (mounted) setState(() => _ride = r);
    } catch (e) {
      debugPrint('Ride did not load: $e');
      if (mounted) setState(() => _failed = _ride == null);
    }
  }

  void _home() => Navigator.of(context).popUntil((r) => r.isFirst);

  Future<void> _pay() async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      await RideService.markPaid(widget.rideId, widget.myEmail);
      if (!mounted) return;
      Toast.good(context, 'Marked as paid');
      _home();
    } catch (e) {
      debugPrint('Pay: $e');
      if (!mounted) return;
      if (e.toString().contains('already paid')) return _home();
      Toast.bad(context, e.toString());
      setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _ride, c = context.c;
    if (r == null) return Scaffold(body: _failed ? RideFailed(onRetry: _load) : const RideLoading());

    final me = r.rider(widget.myEmail), d = r.detailsOf(widget.myEmail);
    final fare = d == null ? widget.fareAmount : me.fare;
    final took = minutesBetween(d?['boardedAt'], d?['droppedAt'] ?? r.raw['completedAt']);
    final driver = firstName(r.driverName);

    return DonePage(
      title: 'You’ve arrived',
      sub: placeName(me.to),
      cards: [
        RCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Pay $driver',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: T.body.copyWith(color: c.sub),
                              ),
                            ),
                            if (r.driverVerified)
                              const Padding(padding: EdgeInsets.only(left: 6), child: Tick(size: 16)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(rupees(fare), style: T.figure(58, color: c.ink)),
                      ],
                    ),
                  ),
                  Avatar(r.driverName, size: 54),
                ],
              ),
              if (me.distance > 0 || took != null) ...[
                const SizedBox(height: 16),
                const Line(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (me.distance > 0) Expanded(child: Fact('Distance', '${me.distance.toStringAsFixed(1)} km')),
                    if ((took ?? 0) > 0) Expanded(child: Fact('Time', lasted(took!))),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
      foot: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RButton('I’ve paid ${rupees(fare)}', busy: _paying, onTap: _pay),
          const SizedBox(height: 10),
          // Stays under Rides until it is paid
          RButton('Pay later', look: Look.outline, onTap: _home),
        ],
      ),
    );
  }
}
