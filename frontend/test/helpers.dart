import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ridify/main.dart';
import 'package:ridify/ui/toast.dart';
import 'package:ridify/ui/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

const me = 'me@test.in';

/// The app's own letters, so widths are the real ones.
Future<void> loadLetters() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bytes = await File('assets/fonts/HankenGrotesk.ttf').readAsBytes();
  await (FontLoader(T.family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

/// Puts a screen on a phone, with the messages that drop in from the top.
Future<void> show(WidgetTester tester, Widget page, {Size size = const Size(390, 844), double text = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  tester.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      theme: ridifyTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
        child: ToastHost(child: child!),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
            child: const Text('home'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('home'));
  await settle(tester);
}

/// Films and waiting dots never settle, so time passes in steps instead.
Future<void> settle(WidgetTester tester, [int steps = 14]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Takes the screen away and lets its timers run out.
Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 8));
}

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

Future<void> withServer(Future<void> Function() body, Future<http.Response> Function(http.Request) answer) =>
    http.runWithClient(body, () => MockClient(answer));

Map<String, dynamic> person(
  String name, {
  int fare = 50,
  int seats = 1,
  int from = 0,
  int to = 9,
  bool verified = false,
  bool paid = false,
}) => {
  'riderName': name,
  'fare': fare,
  'seats': seats,
  'distance': 5,
  'paid': paid,
  'startIndex': from,
  'endIndex': to,
  'pickupLocation': 'Jayanagar, Bengaluru',
  'destination': 'Hebbal, Bengaluru',
  'pickupLat': 12.93,
  'pickupLng': 77.58,
  'destLat': 13.03,
  'destLng': 77.59,
  if (verified) 'verificationStatus': 'verified',
};

Map<String, dynamic> ride([Map<String, dynamic> more = const {}]) => {
  '_id': 'r1',
  'riderEmail': 'd@test.in',
  'riderName': 'Dev Rao',
  'status': 'accepted',
  'totalSeats': 3,
  'fare': 60,
  'vehicleType': 'Sedan',
  'pickupLocation': 'BMSCE, Basavanagudi, Bengaluru',
  'destination': 'Kempegowda Airport, Devanahalli, Bengaluru',
  'pickupLat': 12.94,
  'pickupLng': 77.56,
  'destLat': 13.2,
  'destLng': 77.7,
  'departureTime': '1/1/2027 at 9:00 AM',
  'routePreference': 'flexible',
  'totalDistance': 35.2,
  'passengers': <String>[me],
  'boardedPassengers': <String>[],
  'droppedPassengers': <String>[],
  'arrivedAt': <String>[],
  'paidPassengers': <String>[],
  'requests': <String>[],
  'riderDetails': {me: person('Me', seats: 2)},
  ...more,
};
