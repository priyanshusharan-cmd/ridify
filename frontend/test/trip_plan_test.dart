import 'package:flutter_test/flutter_test.dart';
import 'package:ridify/core/ride_view.dart';
import 'package:ridify/core/trip_plan.dart';

Map<String, dynamic> who(String name, int from, int to, {int seats = 1}) => {
  'riderName': name,
  'pickupLocation': '$name from',
  'destination': '$name to',
  'pickupLat': 28.0 + from / 100,
  'pickupLng': 77.0,
  'destLat': 28.0 + to / 100,
  'destLng': 77.0,
  'startIndex': from,
  'endIndex': to,
  'seats': seats,
  'fare': 50,
};

RideView ride({
  List<String> waiting = const [],
  List<String> boarded = const [],
  List<String> dropped = const [],
  List<String> arrived = const [],
  String route = 'flexible',
  int seats = 4,
  Map<String, dynamic>? details,
}) => RideView({
  '_id': 'r', 'status': 'started', 'totalSeats': seats, 'routePreference': route, 'destLat': 29.0, 'destLng': 77.0,
  // The server keeps people in "passengers" until they are dropped
  'passengers': [...waiting, ...boarded],
  'boardedPassengers': boarded,
  'droppedPassengers': dropped,
  'arrivedAt': arrived,
  'riderDetails': details ?? {'a@t.in': who('Asha', 2, 30), 'b@t.in': who('Bala', 10, 20)},
});

(DriverStep, String?) now(RideView r) => (TripPlan.of(r).step, TripPlan.of(r).current?.who.name);

void main() {
  test('a flexible ride goes pickup, wait, pickup, drop, drop, finish along the road', () {
    expect(now(ride(waiting: ['b@t.in', 'a@t.in'])), (DriverStep.goToPickup, 'Asha'));
    expect(now(ride(waiting: ['b@t.in', 'a@t.in'], arrived: ['a@t.in'])), (DriverStep.waitForRider, 'Asha'));
    expect(now(ride(waiting: ['b@t.in'], boarded: ['a@t.in'])), (DriverStep.goToPickup, 'Bala'));
    expect(now(ride(boarded: ['a@t.in', 'b@t.in'])), (DriverStep.dropRider, 'Bala'));
    expect(now(ride(boarded: ['a@t.in'], dropped: ['b@t.in'])), (DriverStep.dropRider, 'Asha'));
    expect(now(ride(dropped: ['a@t.in', 'b@t.in'])), (DriverStep.finish, null));
  });

  test('it says what comes after, and how far along the trip is', () {
    final p = TripPlan.of(ride(waiting: ['b@t.in'], boarded: ['a@t.in']));
    expect(p.next?.kind, StopKind.drop);
    expect(p.next?.who.name, 'Bala');
    expect((p.done, p.stops.length), (1, 4));
  });

  test('a nonstop ride waits for everyone, then collects at the end', () {
    expect(now(ride(route: 'nonstop', waiting: ['a@t.in', 'b@t.in'], arrived: ['a@t.in', 'b@t.in'])), (
      DriverStep.waitForRider,
      'Asha',
    ));
    expect(now(ride(route: 'nonstop', boarded: ['a@t.in', 'b@t.in'])), (DriverStep.driveToEnd, null));
  });

  test('a shared start waits at the start, then drops people one by one', () {
    expect(now(ride(route: 'shared_start', waiting: ['b@t.in'], boarded: ['a@t.in'], arrived: ['b@t.in'])), (
      DriverStep.waitForRider,
      'Bala',
    ));
    expect(now(ride(route: 'shared_start', boarded: ['a@t.in', 'b@t.in'])), (DriverStep.dropRider, 'Bala'));
  });

  test('someone who doesn’t fit yet is picked up after a seat is free', () {
    final d = {'a@t.in': who('Asha', 2, 15, seats: 2), 'b@t.in': who('Bala', 10, 30)};
    expect(now(ride(seats: 2, details: d, boarded: ['a@t.in'], waiting: ['b@t.in'])), (DriverStep.dropRider, 'Asha'));
    expect(now(ride(seats: 2, details: d, dropped: ['a@t.in'], waiting: ['b@t.in'])), (DriverStep.goToPickup, 'Bala'));
  });

  test('where one gets out and another gets in, out comes first', () {
    final d = {'a@t.in': who('Asha', 2, 10), 'b@t.in': who('Bala', 10, 30)};
    expect(now(ride(details: d, boarded: ['a@t.in'], waiting: ['b@t.in'])), (DriverStep.dropRider, 'Asha'));
  });

  test('the road ahead has the open stops in order and ends at the destination', () {
    expect(TripPlan.ahead(ride(boarded: ['a@t.in'], waiting: ['b@t.in'])).map((p) => p.latitude.toStringAsFixed(2)), [
      '28.10',
      '28.20',
      '28.30',
      '29.00',
    ]);
    expect(TripPlan.aheadFor(ride(waiting: ['a@t.in', 'b@t.in']), 'b@t.in').map((p) => p.latitude.toStringAsFixed(2)), [
      '28.10',
      '28.20',
    ]);
    expect(TripPlan.aheadFor(ride(boarded: ['b@t.in']), 'b@t.in').map((p) => p.latitude.toStringAsFixed(2)), ['28.20']);
    expect(TripPlan.aheadFor(ride(dropped: ['b@t.in']), 'b@t.in'), isEmpty);
  });
}
