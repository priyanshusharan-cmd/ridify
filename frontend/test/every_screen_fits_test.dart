import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:ridify/core/place.dart';
import 'package:ridify/core/ride_view.dart';
import 'package:ridify/core/trip_plan.dart';
import 'package:ridify/main.dart';
import 'package:ridify/screens/admin_panel_screen.dart';
import 'package:ridify/screens/chat_screen.dart';
import 'package:ridify/screens/driver_completing_screen.dart';
import 'package:ridify/screens/find_ride_screen.dart';
import 'package:ridify/screens/home_screen.dart';
import 'package:ridify/screens/live_panels.dart';
import 'package:ridify/screens/live_tracking_screen.dart';
import 'package:ridify/screens/map_picker_screen.dart';
import 'package:ridify/screens/offer_ride_screen.dart';
import 'package:ridify/screens/place_search_screen.dart';
import 'package:ridify/screens/requests_screen.dart';
import 'package:ridify/screens/results_screen.dart';
import 'package:ridify/screens/rider_completing_screen.dart';
import 'package:ridify/screens/root_screen.dart';
import 'helpers.dart';

const long = 'Venkatanarasimharajuvaripeta Krishnamurthy';
const address = 'Sri Venkateshwara College of Engineering Main Gate, International Airport Road, Bengaluru, Karnataka';

/// Opens every screen with awkwardly long names on small and large phones, with
/// normal and large text. A layout that doesn't fit throws, and fails the test.
void main() {
  setUpAll(loadLetters);
  setUp(navigatedRides.clear);

  Map<String, dynamic> busy([Map<String, dynamic> more = const {}]) => ride({
    'riderName': long,
    'driverVerificationStatus': 'verified',
    'pickupLocation': address,
    'destination': address,
    'fare': 9999,
    'totalSeats': 6,
    'vehicleType': 'SUV',
    'passengers': <String>[me, 'a@t.in'],
    'requests': <String>['b@t.in'],
    'riderDetails': {
      for (final e in [me, 'a@t.in', 'b@t.in'])
        e: {...person(long, fare: 9999, seats: 2, verified: true), 'pickupLocation': address, 'destination': address},
    },
    'chatMessages': [
      {
        'sender': long,
        'senderEmail': 'd@test.in',
        'text': 'I am at the gate next to the big tree, look for the white car',
        'timestamp': '2026-12-27T04:00:00Z',
      },
      {
        'sender': 'Me',
        'senderEmail': me,
        'text': 'Coming',
        'timestamp': '2026-12-27T04:01:00Z',
        'replyTo': {'sender': long, 'text': address},
      },
      {'sender': long, 'senderEmail': 'a@t.in', 'text': 'LOCATION:12.9,77.5', 'timestamp': '2026-12-27T04:02:00Z'},
    ],
    ...more,
  });
  final past = busy({
    '_id': 'old',
    'status': 'completed',
    'passengers': <String>[],
    'requests': <String>[],
    'droppedPassengers': [me, 'a@t.in'],
    'kicked': ['b@t.in'],
  });
  const from = Place(address, LatLng(12.93, 77.58)), to = Place(address, LatLng(13.03, 77.59));
  const query = RideQuery(from: from, to: to, seats: 6, walk: 1000);
  final user = {
    '_id': '6b3049ec1778f11cbf260f2d',
    'name': long,
    'email': 'a.very.long.address.that.never.ends@engineering.college.edu',
    'age': '19',
    'verificationStatus': 'verified',
    'createdAt': '2026-12-01T04:00:00Z',
    'idUrl': 'https://x.in/1',
  };

  Widget sheet(Widget child) => Scaffold(
    body: Align(alignment: Alignment.bottomCenter, child: SheetHost(child)),
  );

  final screens = <String, (Widget, List<String>)>{
    'home with a ride': (
      HomeScreen(
        account: const Account(name: long, age: '19', email: me, isAdmin: true),
        shift: ValueNotifier(0),
      ),
      ['Rides', 'History', 'Account'],
    ),
    'find a ride': (const FindRideScreen(userName: 'Me', userEmail: me, to: to), []),
    'offer a ride': (const OfferRideScreen(userName: 'Me', userEmail: me), ['SUV', 'Bike']),
    'place search': (const PlaceSearchScreen(hint: 'Where to?', pin: 'drop'), []),
    'map picker': (const MapPickerScreen(pin: 'pickup', start: LatLng(12.9, 77.5)), []),
    'results': (const ResultsScreen(query: query, userName: 'Me', userEmail: me), ['Sedan']),
    'requests': (RequestsScreen(ride: RideView(busy({'riderEmail': me})), myName: 'Me', myEmail: me), []),
    'before the ride, driving': (
      LiveTrackingScreen(isDriver: true, myEmail: 'd@test.in', rideId: 'r1', ride: busy()),
      [],
    ),
    'before the ride, riding': (LiveTrackingScreen(myEmail: me, rideId: 'r1', ride: busy()), []),
    'live, driving': (
      LiveTrackingScreen(
        isDriver: true,
        myEmail: 'd@test.in',
        rideId: 'live',
        ride: busy({'_id': 'live', 'status': 'started'}),
      ),
      ['I’ve arrived'],
    ),
    'live, riding': (
      LiveTrackingScreen(myEmail: me, rideId: 'live', ride: busy({'_id': 'live', 'status': 'started'})),
      [],
    ),
    'ride finished, driving': (DriverCompletingScreen(rideId: 'old', initialRideData: past), []),
    'ride finished, riding': (RiderCompletingScreen(rideId: 'old', myEmail: me, initialRideData: past), []),
    'chat': (const ChatScreen(myName: 'Me', myEmail: me, otherName: 'Group', rideId: 'r1'), []),
    'admin': (const AdminPanelScreen(), ['Users', 'Rides', 'Verify']),
    'trip overview': (
      sheet(
        TripSheet(
          ride: () => RideView(
            busy({
              'status': 'started',
              'boardedPassengers': [me],
            }),
          ),
          onRemove: (_) {},
        ),
      ),
      [],
    ),
    'rider details': (sheet(RiderSheet(who: TripPlan.of(RideView(busy())).stops.first.who, onRemove: () {})), []),
  };

  for (final (size, text) in const [(Size(320, 568), 1.0), (Size(360, 740), 1.4), (Size(430, 932), 1.0)]) {
    for (final e in screens.entries) {
      testWidgets('${e.key} on ${size.width.round()} by ${size.height.round()}, text x$text', (tester) async {
        await withServer(
          () async {
            await show(tester, e.value.$1, size: size, text: text);
            await settle(tester, 12);
            expect(tester.takeException(), isNull, reason: 'at first');
            for (final tap in e.value.$2) {
              await tester.tap(find.text(tap).hitTestable().last, warnIfMissed: false);
              await settle(tester);
              expect(tester.takeException(), isNull, reason: 'after $tap');
            }
            await close(tester);
          },
          (req) async {
            final path = req.url.path;
            if (path == '/api/rides/search') {
              return reply([
                busy({
                  '_id': 's1',
                  'passengers': <String>[],
                  'requests': <String>[],
                  'computedFare': 9999,
                  'driverVerificationStatus': 'verified',
                }),
              ]);
            }
            if (path == '/api/rides/stats/driver') {
              return reply({'totalRides': 1234, 'totalDistanceKm': 98765, 'totalOnlineTimeMins': 5});
            }
            if (path == '/api/rides/old') return reply(past);
            if (path == '/api/rides/live') return reply(busy({'_id': 'live', 'status': 'started'}));
            if (path.startsWith('/api/rides/')) return reply(busy());
            if (path == '/api/rides') {
              return reply([
                busy(),
                past,
                busy({'_id': 'r9', 'riderEmail': me, 'status': 'started'}),
              ]);
            }
            if (path == '/api/admin/stats') {
              return reply({
                'users': {
                  'total': 12345,
                  'recent': [user, user],
                },
                'rides': {
                  'total': 23456,
                  'active': 111,
                  'available': 10,
                  'accepted': 3,
                  'full': 1,
                  'started': 2,
                  'completed': 7,
                  'cancelled': 5,
                },
              });
            }
            if (path == '/api/admin/users') {
              return reply({
                'users': [user, user..['verificationStatus'] = 'pending'],
                'pagination': {'page': 1, 'pages': 3},
              });
            }
            if (path == '/api/admin/rides') {
              return reply({
                'rides': [busy(), past],
                'pagination': {'page': 2, 'pages': 3},
              });
            }
            if (path == '/api/admin/verifications/pending') {
              return reply({
                'users': [user],
              });
            }
            if (path == '/api/admin/settings/signup-domains') {
              return reply({
                'enabled': true,
                'domains': ['engineering.college.edu', 'x.in'],
              });
            }
            return reply(<String, dynamic>{}, 404);
          },
        );
      });
    }
  }
}

class SheetHost extends StatelessWidget {
  const SheetHost(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}
