import 'dart:convert';
import 'package:ridify/ui/road_map.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:ridify/core/past_ride.dart';
import 'package:ridify/core/place.dart';
import 'package:ridify/core/ride_view.dart';
import 'package:ridify/core/utils.dart';
import 'package:ridify/screens/driver_completing_screen.dart';
import 'package:ridify/screens/live_panels.dart';
import 'package:ridify/screens/place_search_screen.dart';
import 'package:ridify/screens/requests_screen.dart';
import 'package:ridify/screens/results_screen.dart';
import 'package:ridify/screens/ride_history_screen.dart';
import 'package:ridify/services/weather_service.dart';
import 'package:ridify/ui/map.dart';
import 'helpers.dart';

const query = RideQuery(
  from: Place('Jayanagar, Bengaluru', LatLng(12.93, 77.58)),
  to: Place('Hebbal, Bengaluru', LatLng(13.03, 77.59)),
  seats: 1,
  walk: 1000,
);

Map<String, dynamic> found(
  String id,
  String driver,
  int fare, {
  String vehicle = 'Sedan',
  String route = 'flexible',
  int left = 2,
}) => ride({
  '_id': id,
  'riderName': driver,
  'riderEmail': '$id@t.in',
  'computedFare': fare,
  'computedSeatsLeft': left,
  'vehicleType': vehicle,
  'routePreference': route,
  'passengers': <String>[],
  'riderDetails': <String, dynamic>{},
});

void main() {
  setUpAll(loadLetters);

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

  test('free seats are counted on my part of the route only', () {
    final searched = {'startIndex': 20, 'endIndex': 30};
    Map<String, dynamic> with3(int from, int to) => {
      'status': 'accepted',
      'totalSeats': 3,
      'passengers': ['a'],
      'riderDetails': {
        'a': {'seats': 3, 'startIndex': from, 'endIndex': to},
      },
    };
    expect(seatsLeftFor(with3(0, 10), searched), 3);
    expect(seatsLeftFor(with3(0, 25), searched), 0);
    expect(seatsLeftFor(with3(30, 40), searched), 3);
    expect(seatsLeftFor({...with3(0, 10), 'status': 'started'}, searched), 0);
  });

  testWidgets('the driver sees what a request pays in total, and can answer it', (tester) async {
    final calls = <String>[];
    var r = ride({
      'riderEmail': me,
      'passengers': <String>[],
      'requests': ['a@t.in'],
      'riderDetails': {'a@t.in': person('', seats: 2)},
    });
    await withServer(
      () async {
        await show(tester, RequestsScreen(ride: RideView(r), myName: 'Me', myEmail: me));
        expect(find.text('1 new'), findsOneWidget);
        expect(find.text('₹100'), findsOneWidget);
        expect(find.text('Start ride'), findsNothing);
        await tester.tap(find.text('Accept'));
        await settle(tester);
        expect(calls, ['/api/rides/accept/r1/a@t.in']);
        expect(find.text('Riding with you'), findsOneWidget);
        expect(find.text('Start ride'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await close(tester);
      },
      (req) async {
        if (req.method == 'PATCH') {
          calls.add(Uri.decodeComponent(req.url.path));
          r = {
            ...r,
            'requests': <String>[],
            'passengers': ['a@t.in'],
          };
        }
        return reply(r);
      },
    );
  });

  testWidgets('results are cheapest first, filter, and can be booked', (tester) async {
    final asked = <http.Request>[];
    await withServer(
      () async {
        await show(tester, const ResultsScreen(query: query, userName: 'Me', userEmail: me));
        await settle(tester, 12);
        List<String> prices() => [
          for (final t in tester.widgetList<Text>(find.byType(Text)))
            if (t.semanticsLabel?.endsWith('rupees a seat') ?? false) t.data!,
        ];
        expect(prices(), ['₹40', '₹90', '₹200']);
        expect(find.text('Sedan, 1 seat left'), findsOneWidget);

        await tester.tap(find.text('Bike'));
        await settle(tester);
        expect(find.text('No bike rides right now'), findsOneWidget);
        expect(find.text('Change search'), findsNothing);
        await tester.tap(find.text('Clear filters'));
        await settle(tester);
        expect(prices(), ['₹40', '₹90', '₹200']);

        await tester.tap(find.bySemanticsLabel('Sort and filter'));
        await settle(tester);
        expect(find.text('Show 3 rides'), findsOneWidget);
        await tester.tap(find.text('Highest first'));
        await tester.tap(find.text('Nonstop').last);
        await settle(tester, 4);
        await tester.tap(find.text('Show 2 rides'));
        await settle(tester);
        expect(prices(), ['₹200', '₹90']);

        await tester.tap(find.text('Book').first);
        await settle(tester);
        expect(asked.single.url.path, '/api/rides/request/suv');
        expect(asked.single.body, contains('"seats":1'));
        expect(find.text('Asked Sara for a seat'), findsOneWidget);
        expect(find.byType(ResultsScreen), findsNothing);
        expect(tester.takeException(), isNull);
        await close(tester);
      },
      (req) async {
        if (req.method == 'PATCH') asked.add(req);
        return reply([
          found('suv', 'Sara Khan', 200, vehicle: 'SUV', route: 'nonstop'),
          found('low', 'Lena', 40, left: 1),
          found('mid', 'Mo', 90, route: 'nonstop'),
        ]);
      },
    );
  });

  testWidgets('an empty search and a failed one each say what to do next', (tester) async {
    var ok = false;
    await withServer(() async {
      await show(tester, const ResultsScreen(query: query, userName: 'Me', userEmail: me));
      expect(find.text('Couldn’t search'), findsOneWidget);
      ok = true;
      await tester.tap(find.text('Try again'));
      await settle(tester, 25);
      expect(find.text('No rides on this route yet'), findsOneWidget);
      await tester.tap(find.text('Change search'));
      await settle(tester);
      expect(find.byType(ResultsScreen), findsNothing);
      await close(tester);
    }, (_) async => ok ? reply(<Object>[]) : throw http.ClientException('offline'));
  });

  testWidgets('place search shows the answer to what is typed now, not an older one', (tester) async {
    Place? picked;
    Object place(String name) => {
      'features': [
        {
          'properties': {'name': name, 'city': 'Bengaluru'},
          'geometry': {
            'coordinates': [77.5, 12.9],
          },
        },
      ],
    };
    await withServer(
      () async {
        await show(tester, PlaceSearchScreen(hint: 'Where to?', pin: 'drop', onPicked: (p) => picked = p));
        await tester.enterText(find.byType(TextField), 'slow');
        await settle(tester, 6); // asked, still waiting
        await tester.enterText(find.byType(TextField), 'quick');
        await settle(tester, 40);
        expect(find.text('Quick Street'), findsOneWidget);
        expect(find.text('Slow Street'), findsNothing);
        await tester.tap(find.text('Quick Street'));
        expect(picked!.name, 'Quick Street');
        expect(picked!.at.latitude, 12.9);
        await close(tester);
      },
      (req) async {
        final slow = req.url.queryParameters['q'] == 'slow';
        await Future<void>.delayed(Duration(milliseconds: slow ? 2500 : 50));
        return reply(place(slow ? 'Slow Street' : 'Quick Street'));
      },
    );
  });

  testWidgets('driver earnings count every seat and never a no-show', (tester) async {
    await withServer(() async {
      await show(
        tester,
        DriverCompletingScreen(
          rideId: '1',
          initialRideData: {
            'status': 'completed',
            'totalDistance': 12.0,
            'droppedPassengers': ['a@t.in'],
            'kicked': ['b@t.in'],
            'riderDetails': {
              'a@t.in': person('Asha', fare: 60, seats: 2, verified: true),
              'b@t.in': person('NoShow', fare: 60),
            },
          },
        ),
      );
      expect(find.text('₹120'), findsWidgets);
      expect(find.text('NoShow'), findsNothing);
      await close(tester);
    }, (_) async => http.Response('{}', 404));
  });

  test('history knows how each ride ended, and what it was worth', () {
    PastRide? past(Map<String, dynamic> more, [String who = me]) => PastRide.of(RideView(ride(more)), who);
    final hourAgo = DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch;
    expect(past({}), isNull); // still to come
    expect(past({'status': 'cancelled'})!.outcome, Outcome.cancelled);
    expect(
      past({
        'passengers': <String>[],
        'declined': [me],
      })!.outcome,
      Outcome.declined,
    );
    expect(
      past({
        'passengers': <String>[],
        'kicked': [me],
      })!.outcome,
      Outcome.removed,
    );
    expect(
      past({
        'passengers': <String>[],
        'cancelledRequests': [me],
      })!.outcome,
      Outcome.cancelled,
    );
    expect(
      past({
        'status': 'available',
        'passengers': <String>[],
        'requests': [me],
        'expiresAt': hourAgo,
      })!.outcome,
      Outcome.expired,
    );
    expect(past({'status': 'completed'}, 'stranger@t.in'), isNull);

    final over = {
      'status': 'completed',
      'passengers': <String>[],
      'droppedPassengers': [me, 'a@t.in'],
      'kicked': ['b@t.in'],
      'riderDetails': {me: person('Me', seats: 2), 'a@t.in': person('Asha'), 'b@t.in': person('Bala')},
    };
    expect(past(over)!.money, 100); // what I paid
    expect(past(over, 'd@test.in')!.money, 150); // what the driver earned
    expect(past(over, 'd@test.in')!.rode.map((r) => r.name), ['Me', 'Asha']);
    expect(past(over, 'd@test.in')!.left.map((r) => r.name), ['Bala']);
    expect(past({'status': 'cancelled'})!.money, 0);
  });

  testWidgets('a request the driver never answered shows as expired', (tester) async {
    await show(
      tester,
      Scaffold(
        body: RideHistoryScreen(
          userName: 'Me',
          userEmail: me,
          allRides: [
            ride({
              'status': 'available',
              'passengers': <String>[],
              'requests': [me],
              'expiresAt': DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
            }),
          ],
        ),
      ),
    );
    expect(find.text('Expired'), findsOneWidget);
    expect(find.text('₹0'), findsNWidgets(2)); // nothing earned, nothing spent
    await close(tester);
  });

  testWidgets('without road data the map falls back to OpenStreetMap, and says whose it is', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await withServer(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: FlutterMap(
            options: MapOptions(initialCenter: LatLng(28.6, 77.2)),
            children: [MapTiles(), MapCredit()],
          ),
        ),
      );
      await settle(tester);
      final tiles = tester.widget<TileLayer>(find.byType(TileLayer));
      expect(tiles.urlTemplate, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
      expect(find.text('© OpenMapTiles © OpenStreetMap'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }, (_) async => http.Response('', 404));
    while (tester.takeException() != null) {} // the picture tiles have nowhere to come from
  });

  test('map data is read into roads and names', () {
    // A tiny map piece: one primary road and one suburb
    List<int> number(int n) => n < 128 ? [n] : [n & 127 | 128, ...number(n >> 7)];
    List<int> part(int field, List<int> body) => [...number(field << 3 | 2), ...number(body.length), ...body];
    List<int> text(int field, String s) => part(field, utf8.encode(s));
    List<int> layer(String name, List<String> keys, List<String> values, List<int> feature) => part(3, [
      ...text(1, name),
      ...part(2, feature),
      for (final k in keys) ...text(3, k),
      for (final v in values) ...part(4, text(1, v)),
      ...number(5 << 3), ...number(4096),
    ]);
    List<int> shape(List<int> tags, int type, List<int> path) => [
      ...part(2, tags),
      ...number(3 << 3), ...number(type),
      ...part(4, [for (final n in path) ...number(n)]),
    ];
    int zig(int n) => n << 1 ^ (n >> 31);
    final piece = Uint8List.fromList([
      ...layer('transportation', ['class'], ['primary'], shape([0, 0], 2, [9, zig(100), zig(200), 10, zig(50), zig(-20)])),
      ...layer('place', ['class', 'name'], ['suburb', 'Saket'], shape([0, 0, 1, 1], 1, [9, zig(2048), zig(1024)])),
      ...layer('poi', ['class'], ['bench'], shape([0, 0], 1, [9, zig(1), zig(1)])),
    ]);
    final raw = readMapPiece(piece, 1, 1, 0);
    expect(raw.lines.single, [100, 200, 150, 180]);
    expect(raw.names.single.$1, 'Saket');
    expect((raw.names.single.$2, raw.names.single.$3), (.75, .125));
    expect(readMapPiece(Uint8List.fromList(gzip.encode(piece)), 1, 1, 0).lines.single, [100, 200, 150, 180]);
  });

  test('the road ahead gets shorter as the car drives, and notices a wrong turn', () {
    final road = [for (var i = 0; i < 40; i++) LatLng(12.9 + i * .002, 77.5)];
    final ahead = RoadAhead()..show(road, road.first);
    expect(ahead.rest.length, 39);
    expect(ahead.follow(const LatLng(12.9211, 77.5002)), isTrue);
    expect(ahead.rest.first.latitude, closeTo(12.922, 1e-9));
    expect(ahead.follow(const LatLng(12.9211, 77.51)), isFalse); // a kilometre off
  });

  test('WMO codes map to weather kinds and labels', () {
    WeatherNow w(int code, {bool day = true}) =>
        WeatherNow(temperatureC: 26.6, feelsLikeC: 29.2, windKmh: 12.4, humidity: 61, code: code, isDay: day);
    expect(w(0).kind, WeatherKind.clear);
    expect(w(0).label, 'Sunny');
    expect(w(0, day: false).label, 'Clear');
    expect(w(2).kind, WeatherKind.partlyCloudy);
    expect(w(45).kind, WeatherKind.fog);
    expect(w(53).kind, WeatherKind.drizzle);
    expect(w(81).kind, WeatherKind.rain);
    expect(w(75).kind, WeatherKind.snow);
    expect(w(95).kind, WeatherKind.thunder);
  });

  testWidgets('weather is asked once per place and stays away when it can’t be had', (tester) async {
    final asked = <String>[];
    await withServer(
      () async {
        Future<void> at(double lat) async {
          await tester.pumpWidget(const SizedBox());
          await show(
            tester,
            Scaffold(
              body: WeatherNote(key: ValueKey(lat), lat: lat, lng: 77.5),
            ),
          );
        }

        await at(12.97);
        expect(find.text('22°'), findsOneWidget);
        await at(12.971);
        expect(find.text('22°'), findsOneWidget);
        expect(asked, ['12.970']);
        await at(60);
        expect(find.textContaining('°'), findsNothing);
        await close(tester);
      },
      (req) async {
        asked.add(req.url.queryParameters['latitude']!);
        return asked.length == 1
            ? reply({
                'current': {'temperature_2m': 22, 'weather_code': 0},
              })
            : http.Response('', 500);
      },
    );
  });
}
