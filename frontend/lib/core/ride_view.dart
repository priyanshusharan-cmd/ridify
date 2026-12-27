import 'utils.dart';

/// One person on a ride, as the screens need them.
class Rider {
  const Rider({
    required this.email,
    required this.name,
    required this.verified,
    required this.seats,
    required this.fare,
    required this.from,
    required this.to,
    required this.distance,
    required this.arrived,
    required this.boarded,
    required this.dropped,
    required this.paid,
  });

  final String email, name, from, to;
  final bool verified, arrived, boarded, dropped, paid;
  final int seats;

  /// For all the seats they asked for.
  final int fare;
  final double distance;
}

/// Reads a ride from the server. The server's answers are plain maps; every
/// rule about what they mean lives here instead of in the screens.
extension type RideView(Map<String, dynamic> raw) {
  static String _mail(Object? v) => (v ?? '').toString().toLowerCase().trim();
  static List<String> _mails(Object? v) => v is List ? [for (final e in v) _mail(e)] : const [];

  String get id => (raw['_id'] ?? raw['rideId'] ?? '').toString();
  String get status => (raw['status'] ?? '').toString();
  String get driverEmail => _mail(raw['riderEmail']);
  String get driverName => (raw['riderName'] ?? 'Driver').toString();
  bool get driverVerified => raw['driverVerificationStatus'] == 'verified';
  String get vehicle => (raw['vehicleType'] ?? 'Sedan').toString();
  String get route => (raw['routePreference'] ?? 'flexible').toString();
  int get fare => (raw['fare'] as num?)?.round() ?? 0;
  double get distance => (raw['totalDistance'] as num?)?.toDouble() ?? 0;

  List<String> get requests => _mails(raw['requests']);
  List<String> get passengers => _mails(raw['passengers']);
  List<String> get boarded => _mails(raw['boardedPassengers']);
  List<String> get dropped => _mails(raw['droppedPassengers']);

  bool isDriver(String me) => driverEmail == _mail(me);
  bool isRequested(String me) => requests.contains(_mail(me));
  bool isAboard(String me) =>
      passengers.contains(_mail(me)) || boarded.contains(_mail(me)) || dropped.contains(_mail(me));

  /// What the server knows about one rider. Older rides spelled the key
  /// differently.
  Map? detailsOf(String email) {
    final all = raw['riderDetails'];
    if (all is! Map) return null;
    final key = _mail(email);
    final found = all[key] ?? all[key.replaceAll('.', '_dot_')];
    return found is Map ? found : null;
  }

  int seatsOf(String email) {
    final n = detailsOf(email)?['seats'];
    if (n is num) return n.toInt();
    final all = raw['seatAllocations'];
    final key = _mail(email);
    final kept = all is Map ? (all[key] ?? all[key.replaceAll('.', '_dot_')]) : null;
    return kept is num ? kept.toInt() : 1;
  }

  bool hasPaid(String email) =>
      detailsOf(email)?['paid'] == true || _mails(raw['paidPassengers']).contains(_mail(email));

  Rider rider(String email) {
    final d = detailsOf(email), key = _mail(email);
    return Rider(
      email: key,
      name: (d?['riderName'] ?? key.split('@').first).toString(),
      verified: d?['verificationStatus'] == 'verified',
      seats: seatsOf(key),
      fare: totalFareOf(d, fallback: fare * seatsOf(key)),
      from: (d?['pickupLocation'] ?? raw['pickupLocation'] ?? '').toString(),
      to: (d?['destination'] ?? raw['destination'] ?? '').toString(),
      distance: (d?['distance'] as num?)?.toDouble() ?? 0,
      arrived: _mails(raw['arrivedAt']).contains(key),
      boarded: boarded.contains(key) || dropped.contains(key),
      dropped: dropped.contains(key),
      paid: hasPaid(key),
    );
  }

  /// Everyone with a seat, in no particular order.
  List<Rider> get riders => [
    for (final e in {...passengers, ...boarded, ...dropped}) rider(e),
  ];

  int get totalSeats => (raw['totalSeats'] as num?)?.toInt() ?? int.tryParse('${raw['totalSeats']}') ?? 0;
  int get takenSeats => riders.fold(0, (a, r) => a + r.seats);
  int get freeSeats => (totalSeats - takenSeats).clamp(0, 99);

  /// Pickup and drop for this person: a rider's own, or the driver's.
  String fromFor(String me) => (detailsOf(me)?['pickupLocation'] ?? raw['pickupLocation'] ?? '').toString();
  String toFor(String me) => (detailsOf(me)?['destination'] ?? raw['destination'] ?? '').toString();

  bool get started => status == 'started';
  bool get finished => status == 'completed';
  bool get cancelled => status == 'cancelled';
  bool get open => status == 'available' || status == 'accepted' || status == 'full';

  bool get expired {
    final at = raw['expiresAt'];
    final ms = at is num ? at.toInt() : int.tryParse('$at') ?? 0;
    return ms > 0 && DateTime.now().millisecondsSinceEpoch > ms;
  }

  /// Still something to do or wait for, for this person.
  bool isCurrentFor(String me) {
    if (cancelled) return false;
    final out = dropped.contains(_mail(me)), paid = hasPaid(me);
    if (finished) return out && !paid;
    if (out && paid) return false;
    // An offer nobody joined in time is over
    if (expired && passengers.isEmpty && boarded.isEmpty && dropped.isEmpty) return false;
    return isDriver(me) || isRequested(me) || isAboard(me);
  }

  /// On the road, or a rider who still has to pay.
  bool isLiveFor(String me) => started && (isDriver(me) || isAboard(me)) || finished && isAboard(me);

  /// When it leaves. The server keeps this as text: "27/12/2026 at 4:00 PM".
  DateTime? get leaves => parseDeparture((raw['departureTime'] ?? '').toString());
}

DateTime? parseDeparture(String text) {
  final m = RegExp(
    r'^(\d{1,2})/(\d{1,2})/(\d{4})\s+at\s+(\d{1,2}):(\d{2})\s*([AaPp])?',
  ).firstMatch(text.replaceAll(RegExp('[\u00A0\u202F]'), ' '));
  if (m == null) return null;
  var hour = int.parse(m[4]!);
  final half = m[6]?.toLowerCase();
  if (half == 'p' && hour < 12) hour += 12;
  if (half == 'a' && hour == 12) hour = 0;
  return DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!), hour, int.parse(m[5]!));
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Today", "Tomorrow", "Yesterday" or "Sat 2 Jan".
String dayLabel(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final gap = DateTime(t.year, t.month, t.day).difference(DateTime(n.year, n.month, n.day)).inHours / 24;
  return switch (gap.round()) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ => '${_days[t.weekday - 1]} ${t.day} ${_months[t.month - 1]}',
  };
}

/// "4:00 PM"
String clockLabel(DateTime t) =>
    '${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';

/// The first part of an address, short enough for a heading.
String placeName(String address) => address.split(',').first.trim();

/// What is left after the first part, for the smaller line below.
String placeDetail(String address) =>
    address.split(',').skip(1).map((s) => s.trim()).where((s) => s.isNotEmpty).take(2).join(', ');

String rupees(num amount) {
  final s = amount.round().abs().toString();
  // Indian grouping: 1,00,000
  final head = s.length > 3 ? s.substring(0, s.length - 3) : '';
  final tail = s.length > 3 ? s.substring(s.length - 3) : s;
  final grouped = head.replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
  return '${amount < 0 ? '-' : ''}₹${head.isEmpty ? tail : '$grouped,$tail'}';
}

/// "1 h 12 min"
String lasted(int minutes) =>
    minutes < 60 ? '$minutes min' : '${minutes ~/ 60} h${minutes % 60 == 0 ? '' : ' ${minutes % 60} min'}';

/// Whole minutes between two server times, or null when one is missing.
int? minutesBetween(Object? from, Object? to) {
  final a = DateTime.tryParse('$from'), b = DateTime.tryParse('$to');
  return a == null || b == null ? null : b.difference(a).inMinutes.clamp(0, 100000);
}
