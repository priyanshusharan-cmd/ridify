import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:ridify/core/theme_provider.dart';
import 'package:ridify/core/utils.dart';
import 'package:ridify/screens/driver_completing_screen.dart';
import 'package:ridify/screens/login_screen.dart';
import 'package:ridify/screens/ride_history_screen.dart';
import 'package:ridify/widgets/active_rides/request_detail_card.dart';
import 'package:ridify/widgets/address_search_widget.dart';
import 'package:ridify/widgets/find_ride/available_ride_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

const me = 'me@test.in';

Future<void> show(WidgetTester tester, Widget child, {bool page = false}) async {
  // Wide, because the test font's square letters overflow phone-sized rows
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  await tester.pumpWidget(ChangeNotifierProvider(
    create: (_) => ThemeProvider(),
    child: MaterialApp(home: page ? child : Scaffold(body: SingleChildScrollView(child: child))),
  ));
  await tester.pump();
}

void main() {
  test('a rider owes the seat price times their seats', () {
    expect(totalFareOf({'fare': 80, 'seats': 3}), 240);
    expect(totalFareOf({'fare': 80}), 80);
    expect(totalFareOf(null, fallback: 5), 5);
    expect(totalFareOf({'seats': 2}, fallback: 5), 5);
  });

  test('initials survive odd names', () {
    expect(initialsOf('John  Doe'), 'JD');
    expect(initialsOf(' asha '), 'A');
    expect(initialsOf(''), '?');
    expect(initialsOf(null), '?');
    expect(initialOf('👩‍🎓 Sam'), '👩‍🎓');
  });

  testWidgets('the driver sees what a request pays in total', (tester) async {
    await show(tester, RequestDetailCard(
      ride: const {'fare': 100, 'riderDetails': {me: {'riderName': '', 'fare': 50, 'seats': 2, 'distance': 5}}},
      requester: me, isProcessing: false, isDeclineProcessing: false, onAccept: () {}, onDecline: () {},
    ));
    expect(find.text('₹100'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search results show the free seats on my part of the route', (tester) async {
    await show(tester, AvailableRideCard(
      ride: const {
        '_id': '1', 'riderName': 'Driver', 'totalSeats': 3, 'computedSeatsLeft': 3, 'computedFare': 40, 'computedDistance': 4.2,
        'passengers': ['rider-1'], 'riderDetails': {'rider-1': {'seats': 3, 'startIndex': 0, 'endIndex': 10}},
        'startIndex': 20, 'endIndex': 30,
      },
      isSending: false, onBook: () {}, fallbackPickup: '', fallbackDestination: '',
    ));
    expect(find.text('3 Seats Left'), findsOneWidget);
  });

  testWidgets('driver earnings count every seat and never a no-show', (tester) async {
    await show(tester, const DriverCompletingScreen(rideId: '1', initialRideData: {
      'status': 'completed', 'totalDistance': 12.0, 'droppedPassengers': ['a@t.in'], 'kicked': ['b@t.in'],
      'riderDetails': {
        'a@t.in': {'riderName': 'Asha', 'fare': 60, 'seats': 2, 'verificationStatus': 'verified'},
        'b@t.in': {'riderName': 'NoShow', 'fare': 60, 'seats': 1},
      },
    }), page: true);
    expect(find.text('₹120'), findsWidgets);
    expect(find.text('NoShow'), findsNothing);
  });

  testWidgets('a request the driver never answered shows as expired', (tester) async {
    await show(tester, RideHistoryScreen(userName: 'Me', userEmail: me, allRides: [
      {
        '_id': '1', 'status': 'available', 'riderEmail': 'd@test.in', 'riderName': 'Driver', 'requests': const [me], 'passengers': const [],
        'expiresAt': DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
        'departureTime': '1/1/2026 at 9:00 AM', 'riderDetails': <String, dynamic>{me: <String, dynamic>{'fare': 10, 'seats': 1}},
      },
    ]), page: true);
    expect(find.text('Expired'), findsOneWidget);
  });

  testWidgets('editing an address drops the place that was selected before', (tester) async {
    var edited = 0;
    await show(tester, AddressSearchWidget(
      controller: TextEditingController(text: 'Hostel'), hintText: 'Pickup', prefixIcon: Icons.place, iconColor: Colors.green,
      onSelected: (_, _, _) {}, onEdited: () => edited++,
    ));
    await tester.enterText(find.byType(TextField), 'Ho');
    expect(edited, 1);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('after a typo the right address can get a code at once', (tester) async {
    final asked = <String>[];
    await http.runWithClient(() async {
      await show(tester, const LoginScreen(), page: true);
      final email = find.widgetWithText(TextField, 'Email');
      await tester.enterText(email, 'typo@test.in');
      await tester.tap(find.text('Send OTP'));
      await tester.pump();
      await tester.pump();
      expect(find.text('10:00'), findsOneWidget); // waiting for this address
      await tester.enterText(email, 'right@test.in');
      await tester.pump();
      await tester.tap(find.text('Send OTP'));
      await tester.pump();
      await tester.pump();
      expect(find.text('10:00'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5)); // let the message close
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient((req) async {
      asked.add(jsonDecode(req.body)['email']);
      return http.Response('{}', 200);
    }));
    expect(asked, ['typo@test.in', 'right@test.in']);
  });
}
