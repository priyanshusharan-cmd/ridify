import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:ridify/main.dart';
import 'package:ridify/screens/live_tracking_screen.dart';
import 'package:ridify/screens/rider_completing_screen.dart';
import 'helpers.dart';

const driver = 'd@test.in';

/// A server that keeps one ride and changes it the way the real one does.
class RideServer {
  RideServer(this.ride);
  Map<String, dynamic> ride;
  final calls = <String>[];
  bool refuse = false;

  Future<http.Response> answer(http.Request req) async {
    if (!req.url.path.startsWith('/api/rides')) return http.Response('{}', 404);
    final part = req.url.pathSegments;
    if (req.method == 'GET') return reply(ride);
    final what = part[2], who = part.length > 4 ? Uri.decodeComponent(part[4]) : '';
    calls.add('$what $who'.trim());
    if (refuse) return reply({'error': 'Car capacity reached'}, 400);
    List<String> list(String k) => List<String>.from(ride[k] as List);
    ride = {
      ...ride,
      ...switch (what) {
        'start' => {'status': 'started'},
        'arrive' => {
          'arrivedAt': [...list('arrivedAt'), who],
        },
        'board' => {
          'boardedPassengers': [...list('boardedPassengers'), who],
          'arrivedAt': list('arrivedAt')..remove(who),
        },
        'dropoff' => {
          'boardedPassengers': list('boardedPassengers')..remove(who),
          'passengers': list('passengers')..remove(who),
          'droppedPassengers': [...list('droppedPassengers'), who],
        },
        'kick' => {'passengers': list('passengers')..remove(who)},
        'end' => {
          'status': 'completed',
          'droppedPassengers': [...list('droppedPassengers'), ...list('boardedPassengers')],
          'boardedPassengers': <String>[],
        },
        _ => <String, dynamic>{},
      },
    };
    return reply(ride);
  }
}

void main() {
  setUpAll(loadLetters);
  setUp(navigatedRides.clear);

  Future<void> asRider(WidgetTester tester, RideServer s, Future<void> Function() then) => withServer(() async {
    await show(tester, const LiveTrackingScreen(myName: 'Me', myEmail: me, rideId: 'r1'));
    await then();
    expect(tester.takeException(), isNull);
    await close(tester);
  }, s.answer);

  Future<void> asDriver(WidgetTester tester, RideServer s, Future<void> Function() then) => withServer(() async {
    await show(tester, const LiveTrackingScreen(isDriver: true, myName: 'Dev', myEmail: driver, rideId: 'r1'));
    await then();
    expect(tester.takeException(), isNull);
    await close(tester);
  }, s.answer);

  testWidgets('an unpaid ride can be opened again after leaving the payment screen', (tester) async {
    navigatedRides.add('r1'); // shown once before
    await asRider(
      tester,
      RideServer(
        ride({
          'status': 'completed',
          'passengers': <String>[],
          'droppedPassengers': [me],
        }),
      ),
      () async {
        expect(find.byType(RiderCompletingScreen), findsOneWidget);
        expect(find.text('₹100'), findsOneWidget);
        expect(find.text('I’ve paid ₹100'), findsOneWidget);
      },
    );
  });

  testWidgets('a ride that was cancelled while we were offline closes itself', (tester) async {
    await asRider(tester, RideServer(ride({'status': 'cancelled'})), () async {
      expect(find.byType(LiveTrackingScreen), findsNothing);
      expect(find.text('This ride was cancelled'), findsOneWidget);
    });
  });

  testWidgets('being removed shows one message and leads home', (tester) async {
    await asRider(
      tester,
      RideServer(
        ride({
          'passengers': <String>[],
          'kicked': [me],
        }),
      ),
      () async {
        expect(find.text('You’re no longer on this ride'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await settle(tester);
        expect(find.text('home'), findsOneWidget);
        expect(find.byType(LiveTrackingScreen), findsNothing);
      },
    );
  });

  testWidgets('an accepted ride waits for the driver and says who, where and how much', (tester) async {
    await asRider(tester, RideServer(ride()), () async {
      expect(find.text('You’re all set'), findsOneWidget);
      expect(find.text('Be here by 9:00 AM'), findsOneWidget);
      expect(find.text('Jayanagar'), findsOneWidget);
      expect(find.text('₹100'), findsOneWidget);
      expect(find.textContaining('stays private until Dev starts'), findsOneWidget);
    });
  });

  testWidgets('a rider sees the car coming, gets in, and then only the way there', (tester) async {
    final s = RideServer(ride({'status': 'started'}));
    await asRider(tester, s, () async {
      expect(find.text('Dev is on the way'), findsOneWidget);
      expect(find.text('I’m in the car'), findsNothing); // not before the driver is there
    });
    s.ride = {
      ...s.ride,
      'arrivedAt': [me],
    };
    await asRider(tester, s, () async {
      expect(find.text('Board now'), findsOneWidget);
      await tester.tap(find.text('I’m in the car'));
      await settle(tester);
      expect(s.calls, ['board $me']);
      expect(find.text('Your drop'), findsOneWidget);
      expect(find.text('I’m in the car'), findsNothing);
    });
  });

  testWidgets('the driver goes through the whole ride with one button at a time', (tester) async {
    final s = RideServer(
      ride({
        'passengers': <String>['a@t.in', 'b@t.in'],
        'riderDetails': {
          'a@t.in': person('Asha Rao', from: 1, to: 9, seats: 2),
          'b@t.in': person('Bala', from: 5, to: 7),
        },
      }),
    );
    await asDriver(tester, s, () async {
      expect(find.text('Ready to go'), findsOneWidget);
      expect(find.text('Asha Rao'), findsOneWidget);
      Future<void> press(String button) async {
        await tester.tap(find.text(button).hitTestable().last);
        await settle(tester);
      }

      await press('Start ride');
      expect(find.text('Asha Rao gets in here'), findsOneWidget);
      await press('I’ve arrived');
      expect(find.text('Waiting for Asha Rao'), findsOneWidget);
      await press('Asha is in');
      expect(find.text('Bala gets in here'), findsOneWidget);
      await press('I’ve arrived');
      await press('Bala is in');
      await press('Drop off Bala');
      expect(find.text('Collect from Bala'), findsOneWidget);
      await press('Go back'); // nothing happens until the driver has the money
      expect(s.calls.where((c) => c.startsWith('dropoff')), isEmpty);
      await press('Drop off Bala');
      await press('I’ve got ₹50');
      await press('Drop off Asha');
      await press('I’ve got ₹100');
      expect(find.text('Final destination'), findsOneWidget);
      await press('Finish ride');
      expect(find.text('End ride and collect'), findsOneWidget);
      expect(find.text('₹150'), findsOneWidget);
      await press('Confirm and finish');
      await settle(tester);
      expect(find.text('Nice drive'), findsOneWidget);
      expect(s.calls, [
        'start',
        'arrive a@t.in',
        'board a@t.in',
        'arrive b@t.in',
        'board b@t.in',
        'dropoff b@t.in',
        'dropoff a@t.in',
        'end',
      ]);
    });
  });

  testWidgets('a rider who isn’t there can be left behind, after asking', (tester) async {
    final s = RideServer(
      ride({
        'status': 'started',
        'passengers': <String>['a@t.in'],
        'arrivedAt': ['a@t.in'],
        'riderDetails': {'a@t.in': person('Asha')},
      }),
    );
    await asDriver(tester, s, () async {
      await tester.tap(find.text('Riders'));
      await settle(tester);
      await tester.tap(find.text('Remove'));
      await settle(tester);
      expect(find.text('Go without Asha?'), findsOneWidget);
      await tester.tap(find.text('Keep waiting'));
      await settle(tester);
      expect(s.calls, isEmpty);
      await tester.tap(find.text('Riders'));
      await settle(tester);
      await tester.tap(find.text('Remove'));
      await settle(tester);
      await tester.tap(find.text('Remove Asha'));
      await settle(tester);
      expect(s.calls, ['kick a@t.in']);
      expect(find.text('Nobody is riding along any more.'), findsOneWidget);
    });
  });

  testWidgets('when the server says no, the screen goes back to how it really is', (tester) async {
    final s = RideServer(
      ride({
        'status': 'started',
        'passengers': <String>['a@t.in'],
        'riderDetails': {'a@t.in': person('Asha')},
      }),
    )..refuse = true;
    await asDriver(tester, s, () async {
      await tester.tap(find.text('I’ve arrived'));
      await settle(tester);
      expect(find.text('Car capacity reached'), findsOneWidget);
      expect(find.text('Asha gets in here'), findsOneWidget);
    });
  });

  testWidgets('a nonstop ride collects from everyone at the end', (tester) async {
    final s = RideServer(
      ride({
        'status': 'started',
        'routePreference': 'nonstop',
        'passengers': <String>['a@t.in', 'b@t.in'],
        'boardedPassengers': ['a@t.in', 'b@t.in'],
        'riderDetails': {'a@t.in': person('Asha'), 'b@t.in': person('Bala', seats: 2)},
      }),
    );
    await asDriver(tester, s, () async {
      expect(find.text('To Kempegowda Airport'), findsOneWidget);
      await tester.tap(find.text('We’re there'));
      await settle(tester);
      expect(find.text('End ride and collect'), findsOneWidget);
      await tester.tap(find.text('Confirm and finish'));
      await settle(tester, 20);
      expect(s.calls, ['end']);
      expect(find.text('Nice drive'), findsOneWidget);
    });
  });
}
