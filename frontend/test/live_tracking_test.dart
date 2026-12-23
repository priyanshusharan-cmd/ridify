import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ridify/main.dart';
import 'package:ridify/screens/live_tracking_screen.dart';
import 'package:ridify/screens/rider_completing_screen.dart';

const me = 'me@test.in';

Map<String, dynamic> ride(Map<String, dynamic> overrides) => {
  '_id': 'r1', 'riderEmail': 'd@test.in', 'riderName': 'Driver', 'status': 'accepted', 'totalSeats': 3,
  'pickupLocation': 'A', 'destination': 'B', 'departureTime': '1/1/2027 at 9:00 AM', 'routePreference': 'flexible',
  'passengers': [me], 'boardedPassengers': [], 'droppedPassengers': [], 'arrivedAt': [], 'paidPassengers': [], 'requests': [],
  'riderDetails': {me: {'riderName': 'Me', 'fare': 50, 'seats': 2, 'distance': 5, 'paid': false}},
  ...overrides,
};

/// Opens the ride from a home page, with a server that returns [data].
Future<void> openRide(WidgetTester tester, Map<String, dynamic> data) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  FlutterSecureStorage.setMockInitialValues({});
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveTrackingScreen(
      isAlreadyAccepted: true, myName: 'Me', myEmail: me, otherUserName: 'Driver', rideId: 'r1'))),
    child: const Text('home'),
  )))));
  await http.runWithClient(() async {
    await tester.tap(find.text('home'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }, () => MockClient((req) async => http.Response(jsonEncode(data), 200)));
}

void main() {
  setUp(navigatedRides.clear);

  testWidgets('an unpaid ride can be opened again after leaving the payment screen', (tester) async {
    navigatedRides.add('r1'); // shown once before
    await openRide(tester, ride({'status': 'completed', 'passengers': [], 'droppedPassengers': [me]}));
    expect(find.byType(RiderCompletingScreen), findsOneWidget);
    expect(find.text('₹100'), findsOneWidget);
  });

  testWidgets('a ride that was cancelled while we were offline closes itself', (tester) async {
    await openRide(tester, ride({'status': 'cancelled'}));
    expect(find.byType(LiveTrackingScreen), findsNothing);
    expect(find.text('Ride cancelled'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('being removed shows one message and leads home', (tester) async {
    await openRide(tester, ride({'passengers': [], 'kicked': [me]}));
    expect(find.text('Removed from Ride'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(LiveTrackingScreen), findsNothing);
  });

  testWidgets('an accepted ride waits for the driver', (tester) async {
    await openRide(tester, ride({}));
    expect(find.text('Waiting for driver'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
