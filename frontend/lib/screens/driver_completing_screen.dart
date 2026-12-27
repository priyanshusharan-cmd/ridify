import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/ride_view.dart';
import '../services/api_client.dart';
import '../services/ride_service.dart';
import '../ui/controls.dart';
import '../ui/pieces.dart';
import '../ui/tokens.dart';
import 'done_page.dart';
import 'live_panels.dart' show RideFailed, RideLoading;

/// The driver's ride is over: what it earned.
class DriverCompletingScreen extends StatefulWidget {
  const DriverCompletingScreen({super.key, required this.rideId, this.initialRideData});
  final String rideId;
  final Map<String, dynamic>? initialRideData;

  @override
  State<DriverCompletingScreen> createState() => _DriverCompletingScreenState();
}

class _DriverCompletingScreenState extends State<DriverCompletingScreen> {
  late RideView? _ride = widget.initialRideData == null ? null : RideView(widget.initialRideData!);
  bool _failed = false;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    if (_ride == null) _load();
    _loadStats();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final r = RideView(await RideService.getRideById(widget.rideId));
      if (mounted) setState(() => _ride = r);
    } catch (e) {
      debugPrint('Ride did not load: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _loadStats() async {
    try {
      final res = await ApiClient.get('/api/rides/stats/driver');
      if (mounted && res.statusCode == 200) setState(() => _stats = jsonDecode(res.body) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Stats did not load: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _ride, c = context.c;
    if (r == null) return Scaffold(body: _failed ? RideFailed(onRetry: _load) : const RideLoading());

    // Only people who really rode; someone who never got in or was removed pays nothing
    final kicked = {for (final e in r.raw['kicked'] as List? ?? const []) e.toString().toLowerCase()};
    final rode = r.riders.where((p) => p.boarded && !kicked.contains(p.email)).toList();
    final earned = rode.fold(0, (n, p) => n + p.fare);
    final km = r.distance > 0 ? ', ${r.distance.toStringAsFixed(1)} km' : '';
    final rides = (_stats?['totalRides'] as num?)?.toInt() ?? 0;

    return DonePage(
      title: 'Nice drive',
      sub:
          '${placeName(r.raw['pickupLocation']?.toString() ?? '')} to ${placeName(r.raw['destination']?.toString() ?? '')}$km',
      cards: [
        RCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('You earned', style: T.body.copyWith(color: c.sub)),
              const SizedBox(height: 6),
              Text(rupees(earned), style: T.figure(58, color: c.ink)),
              const SizedBox(height: 16),
              const Line(),
              for (final p in rode)
                PersonRow(
                  name: p.name,
                  verified: p.verified,
                  avatar: 40,
                  height: 62,
                  trailing: Text(rupees(p.fare), style: T.figure(20, color: c.ink)),
                ),
              if (rode.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text('Nobody rode along this time.', style: T.body.copyWith(color: c.sub)),
                ),
            ],
          ),
        ),
        if (rides > 0)
          RCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your driving so far', style: T.strong.copyWith(color: c.ink)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Fact('Rides', '$rides')),
                    Expanded(child: Fact('Time', lasted((_stats?['totalOnlineTimeMins'] as num?)?.toInt() ?? 0))),
                    Expanded(child: Fact('Distance', '${(_stats?['totalDistanceKm'] as num?)?.round() ?? 0} km')),
                  ],
                ),
              ],
            ),
          ),
      ],
      foot: RButton('Back to home', onTap: () => Navigator.of(context).popUntil((r) => r.isFirst)),
    );
  }
}
