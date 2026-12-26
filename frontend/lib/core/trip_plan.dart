import 'package:latlong2/latlong.dart';
import 'ride_view.dart';

enum StopKind { pickup, drop }

/// One thing the driver does on the way.
class TripStop {
  const TripStop({required this.kind, required this.who, required this.order, required this.done, this.at});
  final StopKind kind;
  final Rider who;
  final num order;
  final bool done;
  final LatLng? at;

  String get place => placeName(kind == StopKind.pickup ? who.from : who.to);
}

/// What the driver should do right now.
enum DriverStep {
  /// Drive to someone.
  goToPickup,

  /// Standing at the pickup, waiting for them to get in.
  waitForRider,

  /// Take someone to where they get out.
  dropRider,

  /// Everyone is in on a nonstop ride: drive to the end and collect there.
  driveToEnd,

  /// Nobody left to drive.
  finish,
}

/// The driver's trip as a list of stops, and which one is next.
///
/// The screens only show what this says, so the order of the day is decided in
/// one place.
class TripPlan {
  TripPlan._(this.stops, this.step, this.current, this.next);

  final List<TripStop> stops;
  final DriverStep step;
  final TripStop? current, next;

  int get done => stops.where((s) => s.done).length;

  factory TripPlan.of(RideView ride) {
    final nonstop = ride.route == 'nonstop';
    LatLng? spot(Map? d, String lat, String lng) =>
        d?[lat] is num && d?[lng] is num ? LatLng((d![lat] as num).toDouble(), (d[lng] as num).toDouble()) : null;

    final stops = <TripStop>[
      for (final r in ride.riders) ...[
        TripStop(
          kind: StopKind.pickup,
          who: r,
          order: (ride.detailsOf(r.email)?['startIndex'] as num?) ?? 0,
          done: r.boarded,
          at: spot(ride.detailsOf(r.email), 'pickupLat', 'pickupLng'),
        ),
        TripStop(
          kind: StopKind.drop,
          who: r,
          order: (ride.detailsOf(r.email)?['endIndex'] as num?) ?? 9999,
          done: r.dropped,
          at: spot(ride.detailsOf(r.email), 'destLat', 'destLng'),
        ),
      ],
    ];
    // Along the road; at the same spot someone gets out before the next gets in
    final place = {for (final (i, s) in stops.indexed) s: i};
    stops.sort((a, b) {
      if (a.done != b.done) return a.done ? -1 : 1;
      final along = a.order.compareTo(b.order);
      if (along != 0) return along;
      if (a.kind != b.kind) return a.kind == StopKind.drop ? -1 : 1;
      return place[a]!.compareTo(place[b]!);
    });

    final inCar = ride.riders.where((r) => r.boarded && !r.dropped).fold(0, (n, r) => n + r.seats);
    final seats = ride.totalSeats == 0 ? 4 : ride.totalSeats;
    bool possible(TripStop s) =>
        !s.done && (s.kind == StopKind.pickup ? inCar + s.who.seats <= seats : s.who.boarded && !nonstop);

    final current = stops.where(possible).firstOrNull;
    if (current == null) {
      return TripPlan._(stops, inCar > 0 ? DriverStep.driveToEnd : DriverStep.finish, null, null);
    }
    final next = nonstop && current.kind == StopKind.drop
        ? null
        : stops.where((s) => !s.done && s != current && !(nonstop && s.kind == StopKind.drop)).firstOrNull;
    return TripPlan._(
      stops,
      current.kind == StopKind.drop
          ? DriverStep.dropRider
          : current.who.arrived
          ? DriverStep.waitForRider
          : DriverStep.goToPickup,
      current,
      next,
    );
  }

  /// The places still ahead, in order, ending where the ride ends.
  static List<LatLng> ahead(RideView ride) {
    final end = ride.raw['destLat'] is num && ride.raw['destLng'] is num
        ? LatLng((ride.raw['destLat'] as num).toDouble(), (ride.raw['destLng'] as num).toDouble())
        : null;
    final all = [
      for (final s in TripPlan.of(ride).stops)
        if (!s.done) ?s.at,
      ?end,
    ];
    return [
      for (final (i, p) in all.indexed)
        if (i == 0 || p != all[i - 1]) p,
    ];
  }

  /// The places still ahead for one rider: their pickup until they are in, and
  /// their drop.
  static List<LatLng> aheadFor(RideView ride, String me) {
    final r = ride.rider(me);
    if (r.dropped) return const [];
    return [
      for (final s in TripPlan.of(ride).stops)
        if (s.who.email == r.email && !s.done) ?s.at,
    ];
  }
}
