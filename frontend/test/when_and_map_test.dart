import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:ridify/ui/road_map.dart';
import 'package:ridify/ui/when_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers.dart';

void main() {
  setUpAll(loadLetters);

  testWidgets('the clock is turned to the hour, then to the minutes', (tester) async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    Leaving? chosen;
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                chosen = await askWhen(context, DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 14, 5)),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    final face = tester.getRect(find.descendant(of: find.byType(ClockFace), matching: find.byType(CustomPaint)).last);
    Future<void> point(double dx, double dy) async {
      await tester.tapAt(face.center + Offset(dx, dy) * face.width * .38);
      await settle(tester, 8);
    }

    await point(-1, 0); // nine o'clock
    await point(0, 1); // half past
    await tester.tap(find.text('AM'));
    await settle(tester);
    await tester.tap(find.text('Leave tomorrow at 9:30 AM'));
    await settle(tester);
    expect(chosen?.at, DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9, 30));
  });

  testWidgets('the calendar starts today, ends in a week, and goes on to the clock', (tester) async {
    Leaving? chosen;
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => chosen = await askWhen(context, null, clock: false),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    final day = DateTime.now().add(const Duration(days: 3));
    await tester.tap(find.text('${day.day}').last);
    await settle(tester);
    expect(find.byType(ClockFace), findsOneWidget);
    await tester.tap(find.textContaining('Leave ').last);
    await settle(tester);
    expect((chosen!.at!.day, chosen!.at!.month), (day.day, day.month));
  });

  testWidgets('roads get drawn, also when many squares need the same piece at once', (tester) async {
    List<int> number(int n) => n < 128 ? [n] : [n & 127 | 128, ...number(n >> 7)];
    List<int> part(int field, List<int> body) => [...number(field << 3 | 2), ...number(body.length), ...body];
    final piece = part(3, [
      ...part(1, utf8.encode('transportation')),
      ...part(2, [
        ...part(2, [0, 0]),
        ...number(3 << 3),
        2,
        ...part(4, [9, ...number(200), ...number(200), 10, ...number(6000), ...number(6000)]),
      ]),
      ...part(3, utf8.encode('class')),
      ...part(4, part(1, utf8.encode('primary'))),
    ]);
    SharedPreferences.setMockInitialValues({});
    await withServer(
      () async {
        await tester.runAsync(RoadData.instance.open);
        await tester.pumpWidget(
          const MaterialApp(
            home: FlutterMap(
              options: MapOptions(initialCenter: LatLng(28.6, 77.2), initialZoom: 12),
              children: [RoadMap()],
            ),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
          await tester.pump(const Duration(milliseconds: 100));
        }
        final drawn = tester.widgetList<RawImage>(find.byType(RawImage)).where((i) => i.image != null);
        expect(drawn.length, greaterThan(8));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      },
      (req) async => req.url.path == '/planet'
          ? reply({
              'tiles': ['https://tiles.openfreemap.org/planet/test/{z}/{x}/{y}.pbf'],
            })
          : http.Response.bytes(piece, 200),
    );
  });
}
