import 'package:flutter_test/flutter_test.dart';
import 'package:ridify/core/ride_view.dart';

RideView ride([Map<String, dynamic> more = const {}]) => RideView({
  '_id': 'r1',
  'riderEmail': 'Driver@Test.in',
  'riderName': 'Asha',
  'status': 'available',
  'fare': 100,
  'totalSeats': 4,
  'pickupLocation': 'Connaught Place, New Delhi',
  'destination': 'Cyber City, Gurugram',
  'departureTime': '27/12/2026 at 4:05\u202FPM',
  ...more,
});

void main() {
  test('knows who is who, whatever the letter case', () {
    final r = ride({
      'requests': ['A@test.in'],
      'passengers': ['b@test.in'],
    });
    expect(r.isDriver('driver@test.in'), isTrue);
    expect(r.isRequested('a@test.in'), isTrue);
    expect(r.isAboard('B@test.in'), isTrue);
    expect(r.isAboard('a@test.in'), isFalse);
  });

  test('a rider pays per seat, and seats left follow', () {
    final r = ride({
      'passengers': ['b@test.in'],
      'riderDetails': {
        'b@test.in': {'riderName': 'Bala', 'fare': 74, 'seats': 2, 'pickupLocation': 'Dhaula Kuan, Delhi'},
      },
    });
    final b = r.rider('b@test.in');
    expect((b.name, b.seats, b.fare, b.from), ('Bala', 2, 148, 'Dhaula Kuan, Delhi'));
    expect((r.takenSeats, r.freeSeats), (2, 2));
  });

  test('finds details saved under the older key', () {
    final r = ride({
      'riderDetails': {
        'b@test_dot_in': {'riderName': 'Bala'},
      },
    });
    expect(r.rider('b@test.in').name, 'Bala');
  });

  test('an offer nobody joined ends when it expires', () {
    expect(ride({'expiresAt': 1}).isCurrentFor('driver@test.in'), isFalse);
    expect(
      ride({
        'expiresAt': 1,
        'passengers': ['b@test.in'],
      }).isCurrentFor('driver@test.in'),
      isTrue,
    );
  });

  test('a finished ride stays until the rider has paid', () {
    final due = {
      'status': 'completed',
      'droppedPassengers': ['b@test.in'],
    };
    expect(ride(due).isCurrentFor('b@test.in'), isTrue);
    expect(
      ride({
        ...due,
        'paidPassengers': ['b@test.in'],
      }).isCurrentFor('b@test.in'),
      isFalse,
    );
  });

  test('reads departure times in both clocks', () {
    expect(ride().leaves, DateTime(2026, 12, 27, 16, 5));
    expect(parseDeparture('1/2/2027 at 12:00 AM'), DateTime(2027, 2, 1));
    expect(parseDeparture('1/2/2027 at 18:30'), DateTime(2027, 2, 1, 18, 30));
    expect(parseDeparture('soon'), isNull);
  });

  test('writes days, times, places and money the way people say them', () {
    final now = DateTime(2026, 12, 27, 23);
    expect(dayLabel(DateTime(2026, 12, 27, 1), now: now), 'Today');
    expect(dayLabel(DateTime(2026, 12, 28), now: now), 'Tomorrow');
    expect(dayLabel(DateTime(2027, 1, 2), now: now), 'Sat 2 Jan');
    expect(clockLabel(DateTime(2026, 1, 1, 0, 7)), '12:07 AM');
    expect((placeName('A, B, C, D'), placeDetail('A, B, C, D')), ('A', 'B, C'));
    expect((rupees(74), rupees(1000), rupees(1234567)), ('₹74', '₹1,000', '₹12,34,567'));
  });
}
