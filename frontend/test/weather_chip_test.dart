import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridify/services/weather_service.dart';
import 'package:ridify/widgets/live_tracking/weather_chip.dart';

WeatherNow _w(int code, {bool day = true}) => WeatherNow(
    temperatureC: 26.6, feelsLikeC: 29.2, windKmh: 12.4, humidity: 61, code: code, isDay: day);

void main() {
  testWidgets('weather follows the viewed area and reuses nearby readings', (tester) async {
    final queries = <String>[];
    await http.runWithClient(() async {
      Future<void> move(double lat) async {
        await tester.pumpWidget(MaterialApp(home: Scaffold(
          body: WeatherChip(location: LatLng(lat, 77.5)),
        )));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      await move(12.97);
      expect(find.text('22°'), findsOneWidget);
      await move(12.9701);
      await move(28.61);
      expect(queries, ['12.970', '28.610']);
      expect(find.text('16°'), findsOneWidget);
    }, () => MockClient((request) async {
      queries.add(request.url.queryParameters['latitude']!);
      final temp = queries.length == 1 ? 22 : 16;
      return http.Response('{"current":{"temperature_2m":$temp,"weather_code":0}}', 200);
    }));
  });

  test('WMO codes map to weather kinds and labels', () {
    expect(_w(0).kind, WeatherKind.clear);
    expect(_w(0).label, 'Sunny');
    expect(_w(0, day: false).label, 'Clear');
    expect(_w(2).kind, WeatherKind.partlyCloudy);
    expect(_w(45).kind, WeatherKind.fog);
    expect(_w(53).kind, WeatherKind.drizzle);
    expect(_w(81).kind, WeatherKind.rain);
    expect(_w(75).kind, WeatherKind.snow);
    expect(_w(95).kind, WeatherKind.thunder);
  });

  testWidgets('shows temperature, and details after a tap', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: WeatherChip(location: null, initialWeather: _w(61)))),
    ));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('27°'), findsOneWidget);
    expect(find.text('Rain'), findsNothing);

    await tester.tap(find.byType(WeatherChip));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Rain'), findsOneWidget);
    expect(find.text('Feels 29°'), findsOneWidget);
    expect(find.text('12 km/h'), findsOneWidget);
    expect(find.text('61%'), findsOneWidget);
  });

  for (final dark in [true, false]) {
    testWidgets('weather fits narrow screens and collapses in dark=$dark', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        home: Scaffold(body: Align(
          alignment: Alignment.topRight,
          child: SizedBox(width: 265, child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3), disableAnimations: true),
            child: WeatherChip(location: null, initialWeather: _w(95), initiallyExpanded: true),
          )),
        )),
      ));
      expect(find.text('Thunderstorm'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('27°'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Thunderstorm'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('renders nothing until weather arrives', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: WeatherChip(location: null))));
    expect(find.textContaining('°'), findsNothing);
  });
}
