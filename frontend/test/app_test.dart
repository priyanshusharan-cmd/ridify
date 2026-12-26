import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ridify/core/feature_flags.dart';
import 'package:ridify/main.dart';
import 'package:ridify/ui/toast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers.dart';

void main() {
  setUpAll(loadLetters);

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
  }

  testWidgets('the splash leads to log in, and signing up stays on the same page', (tester) async {
    await http.runWithClient(() async {
      await start(tester);
      expect(find.text('Share the road. Split the cost.'), findsOneWidget);
      await settle(tester, 40);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'someone@test.in');
      await tester.tap(find.text('Create an account'));
      await settle(tester);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      // What was typed is still there, and it is still the first page
      expect(find.text('someone@test.in'), findsOneWidget);
      expect(navigatorKey.currentState!.canPop(), isFalse);
      expect(tester.takeException(), isNull);
      await close(tester);
    }, () => MockClient((_) async => http.Response('{}', 200)));
  });

  testWidgets('after a typo the right address can get a code at once', (tester) async {
    final asked = <String>[];
    await http.runWithClient(
      () async {
        await start(tester);
        await settle(tester, 40);
        await tester.tap(find.text('Email code'));
        await settle(tester, 5);
        await tester.enterText(find.byType(TextField).first, 'typo@test.in');
        await tester.tap(find.text('Send code'));
        await settle(tester, 3);
        expect(find.text('10:00'), findsOneWidget); // waiting for this address
        await tester.enterText(find.byType(TextField).first, 'right@test.in');
        await settle(tester, 2);
        await tester.tap(find.text('Send code'));
        await settle(tester, 3);
        expect(find.text('10:00'), findsOneWidget);
        await close(tester);
      },
      () => MockClient((req) async {
        if (req.url.path.contains('otp')) asked.add(RegExp(r'"email":"([^"]+)"').firstMatch(req.body)![1]!);
        return http.Response('{}', 200);
      }),
    );
    expect(asked, ['typo@test.in', 'right@test.in']);
  });

  testWidgets('a message shows on any screen, goes by itself, and speaks plainly', (tester) async {
    await show(tester, const Scaffold(body: Text('page')));
    Toast.bad(tester.element(find.text('page')), 'Exception: SocketException: Failed host lookup');
    await settle(tester, 5);
    expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
    await settle(tester, 60);
    expect(find.text('No internet. Check your connection and try again.').hitTestable(), findsNothing);
    await close(tester);
  });

  test('ride and profile actions are switched on', () {
    expect(FeatureFlags.showChatButton, isTrue);
    expect(FeatureFlags.showFlexibleRouteOptions, isTrue);
    expect(FeatureFlags.showVerifyAccountButton, isTrue);
  });
}
