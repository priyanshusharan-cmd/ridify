import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ridify/core/feature_flags.dart';
import 'package:ridify/core/socket_service.dart';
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

  testWidgets('the splash waits for a sleeping server, then goes on by itself', (tester) async {
    var awake = false, reachable = true;
    await http.runWithClient(
      () async {
        await start(tester);
        await settle(tester, 30);
        expect(find.text('Connecting to server'), findsOneWidget);
        expect(find.text('Welcome back'), findsNothing);
        await settle(tester, 400); // Render can take most of a minute
        expect(find.text('Waking up the server'), findsOneWidget);
        expect(find.text('Try again'), findsNothing);
        reachable = false; // no internet
        await settle(tester, 80);
        expect(find.text('Can’t reach the server.'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(find.text('Welcome back'), findsNothing);
        reachable = awake = true;
        await tester.tap(find.text('Try again'));
        await settle(tester, 20);
        expect(find.text('Welcome back'), findsOneWidget);
        expect(find.text('Connecting to server'), findsNothing);
        await close(tester);
      },
      () => MockClient((req) async {
        if (!reachable) throw http.ClientException('no route to host');
        return http.Response('{}', awake ? 200 : 502);
      }),
    );
  });

  testWidgets('after logging in, the keyboard does not throw you back to Home', (tester) async {
    await http.runWithClient(
      () async {
        await start(tester);
        await settle(tester, 40);
        await tester.enterText(find.byType(TextField).first, 'me@test.in');
        await tester.enterText(find.byType(TextField).at(1), 'long-enough');
        await tester.tap(find.text('Log in'));
        await settle(tester, 30);
        expect(find.text('Where to?'), findsOneWidget);
        await tester.tap(find.text('Account'));
        await settle(tester);
        // Only the page in front is there for a screen reader
        final semantics = tester.ensureSemantics();
        await settle(tester, 2);
        expect(find.semantics.byLabel('Ridify'), findsNothing);
        expect(find.semantics.byLabel('Home'), findsOneWidget);
        semantics.dispose();
        await tester.tap(find.text('Name'));
        await settle(tester);
        await tester.enterText(find.byType(TextField).last, 'Someone New');
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await settle(tester);
        expect(find.text('Someone New'), findsOneWidget);
        expect(find.text('Delete account'), findsOneWidget); // still the Account page behind
        expect(find.text('Where to?'), findsNothing);
        await close(tester);
        SocketService().dispose();
        await tester.pump(const Duration(seconds: 25));
      },
      () => MockClient((req) async {
        if (req.url.path.endsWith('/login')) {
          return reply({
            'token': 'a',
            'accessToken': 'a',
            'refreshToken': 'b',
            'email': 'me@test.in',
            'name': 'Me',
            'user': {'email': 'me@test.in', 'name': 'Me', 'age': '19'},
          });
        }
        if (req.url.path.endsWith('/rides')) return reply([]);
        return reply({'email': 'me@test.in', 'name': 'Me', 'age': '19'});
      }),
    );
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
