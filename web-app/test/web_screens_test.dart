import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ridify/main.dart';
import 'package:ridify/screens/offer_ride_screen.dart';
import 'package:ridify/screens/ride_history_screen.dart';
import 'package:ridify/ui/toast.dart';
import 'package:ridify/ui/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs before every web build, so a broken page never gets published.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // The app's own letters, so widths are the real ones
    final bytes = await File('assets/fonts/HankenGrotesk.ttf').readAsBytes();
    await (FontLoader(T.family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  // Films never settle, so time passes in steps
  Future<void> settle(WidgetTester tester, [int steps = 14]) async {
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  void browser(WidgetTester tester, double width) {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  }

  Future<void> offline(Future<void> Function() body) =>
      http.runWithClient(body, () => MockClient((_) async => http.Response('{}', 200)));

  // A narrow phone browser, and the widest the page gets on a computer
  for (final width in [390.0, 480.0]) {
    testWidgets('log in and sign up at $width', (tester) async {
      browser(tester, width);
      await offline(() async {
        await tester.pumpWidget(const MyApp());
        await settle(tester, 40);
        expect(find.text('Welcome back'), findsOneWidget);
        await tester.tap(find.text('Log in'));
        await settle(tester, 4);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Create an account'));
        await settle(tester);
        expect(find.text('Full name'), findsOneWidget);
        expect(find.text('Create account'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 25));
      });
    });

    testWidgets('offering a ride and an empty history at $width', (tester) async {
      browser(tester, width);
      await offline(() async {
        Widget page(Widget child) => MaterialApp(theme: ridifyTheme(), home: ToastHost(child: child));
        await tester.pumpWidget(page(const OfferRideScreen(userName: 'Test', userEmail: 'test@example.com')));
        await settle(tester);
        expect(find.text('Offer a ride'), findsOneWidget);
        expect(find.text('Offer ride'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(
          page(
            Scaffold(
              body: RideHistoryScreen(
                userName: 'Test',
                userEmail: 'test@example.com',
                allRides: const [],
                onRefresh: () async => true,
              ),
            ),
          ),
        );
        await settle(tester);
        expect(find.text('No rides yet'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
      });
    });
  }
}
