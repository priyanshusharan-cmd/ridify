import 'ride_view.dart';

enum Outcome {
  done('Completed'),
  cancelled('Cancelled'),
  declined('Declined'),
  removed('Removed'),
  expired('Expired');

  const Outcome(this.label);
  final String label;
}

/// A ride that is over for one person, and what it came to for them.
class PastRide {
  PastRide._(this.ride, this.me, this.drove, this.outcome);
  final RideView ride;
  final String me;
  final bool drove;
  final Outcome outcome;

  /// Null while there is still something to do or wait for.
  static PastRide? of(RideView r, String email) {
    final me = email.trim().toLowerCase();
    bool on(String list) => (r.raw[list] as List? ?? const []).any((e) => e.toString().trim().toLowerCase() == me);
    final drove = r.isDriver(me);
    final declined = on('declined'), removed = on('kicked'), calledOff = on('cancelledRequests');
    final expired = !r.cancelled && !r.finished && r.expired && r.riders.isEmpty;
    final over = r.finished || r.cancelled || declined || removed || calledOff || expired || r.dropped.contains(me);
    final mine = drove || r.isAboard(me) || declined || removed || calledOff || expired && r.isRequested(me);
    if (!over || !mine) return null;
    return PastRide._(
      r,
      me,
      drove,
      removed
          ? Outcome.removed
          : declined
          ? Outcome.declined
          : r.cancelled || calledOff
          ? Outcome.cancelled
          : expired
          ? Outcome.expired
          : Outcome.done,
    );
  }

  /// Newest first.
  static List<PastRide> all(List<dynamic> rides, String email) {
    final old = DateTime(2000);
    return [for (final r in rides.whereType<Map<String, dynamic>>()) ?PastRide.of(RideView(r), email)]
      ..sort((a, b) => (b.ride.leaves ?? old).compareTo(a.ride.leaves ?? old));
  }

  bool get happened => outcome == Outcome.done;

  Set<String> get _removed => {
    for (final e in ride.raw['kicked'] as List? ?? const []) e.toString().trim().toLowerCase(),
  };

  /// Everyone who really rode along.
  List<Rider> get rode => happened
      ? [
          for (final p in ride.riders)
            if (p.boarded && !_removed.contains(p.email)) p,
        ]
      : const [];

  /// Those who had a seat and lost it.
  List<Rider> get left => [
    for (final e in _removed)
      if (ride.detailsOf(e) != null) ride.rider(e),
  ];

  /// Earned by the driver or paid by the rider. Nothing if it didn't happen.
  int get money => !happened ? 0 : (drove ? rode.fold(0, (n, p) => n + p.fare) : ride.rider(me).fare);

  /// What it would have been, for a ride that didn't happen.
  int get price => drove || ride.detailsOf(me) == null ? ride.fare : ride.rider(me).fare;

  String get from => ride.fromFor(me);
  String get to => ride.toFor(me);
  double get km => !happened ? 0 : (drove ? ride.distance : ride.rider(me).distance);

  /// How long it took: the whole drive, or the part they were in the car for.
  int? get minutes {
    if (!happened) return null;
    if (drove) return minutesBetween(ride.raw['startedAt'], ride.raw['completedAt']);
    final d = ride.detailsOf(me);
    return minutesBetween(d?['boardedAt'], d?['droppedAt'] ?? ride.raw['completedAt']);
  }
}
