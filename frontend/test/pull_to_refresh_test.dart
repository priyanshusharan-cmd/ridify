import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridify/screens/home_screen.dart';
import 'package:ridify/screens/root_screen.dart';
import 'package:ridify/ui/refresh.dart';
import 'helpers.dart';

/// Follows something frame by frame through a pull, a wait with the finger held
/// still, and letting go. A page that jitters shows up as a sudden step.
Future<({List<double> drag, List<double> still, List<double> after})> follow(
  WidgetTester tester,
  double Function() place, {
  double by = 320,
}) async {
  const frame = Duration(milliseconds: 16);
  final drag = <double>[], still = <double>[], after = <double>[];
  final finger = await tester.startGesture(const Offset(190, 480));
  for (var y = 0.0; y < by; y += 8) {
    await finger.moveBy(const Offset(0, 8));
    await tester.pump(frame);
    drag.add(place());
  }
  for (var i = 0; i < 40; i++) {
    await tester.pump(frame);
    still.add(place());
  }
  await finger.up();
  after.add(place());
  for (var i = 0; i < 240; i++) {
    await tester.pump(frame);
    after.add(place());
  }
  return (drag: drag, still: still, after: after);
}

/// The most the movement changes from one frame to the next.
double jerk(List<double> p) {
  var worst = 0.0;
  for (var i = 2; i < p.length; i++) {
    final d = ((p[i] - p[i - 1]) - (p[i - 1] - p[i - 2])).abs();
    if (d > worst) worst = d;
  }
  return worst;
}

void expectSmooth(({List<double> drag, List<double> still, List<double> after}) p) {
  for (var i = 1; i < p.drag.length; i++) {
    expect(p.drag[i], greaterThanOrEqualTo(p.drag[i - 1] - .01), reason: 'went back up while pulling down, frame $i');
  }
  expect(jerk(p.drag.skip(3).toList()), lessThan(2.5), reason: 'jumped while pulling');
  expect(p.still.last, closeTo(p.still.first, .5), reason: 'moved while the finger held still');
  expect(jerk(p.after), lessThan(8), reason: 'jumped after letting go');
}

void main() {
  setUpAll(loadLetters);

  testWidgets('pulling again and again while it refreshes moves nothing', (tester) async {
    var asked = 0;
    await show(
      tester,
      Scaffold(
        body: RefreshPage(
          top: 47,
          onRefresh: () async => asked++,
          slivers: const [SliverToBoxAdapter(child: SizedBox(height: 300, child: Text('first')))],
        ),
      ),
    );
    double place() => tester.getTopLeft(find.text('first')).dy;
    final start = place(), path = <double>[];
    Future<void> pull() async {
      final finger = await tester.startGesture(const Offset(190, 480));
      for (var i = 0; i < 8; i++) {
        await finger.moveBy(const Offset(0, 40));
        await tester.pump(const Duration(milliseconds: 16));
        path.add(place());
      }
      await finger.up();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        path.add(place());
      }
    }

    await pull();
    final deepest = path.reduce((a, b) => a > b ? a : b);
    path.clear();
    while (path.length < 40) {
      await pull(); // still busy with the first one
    }
    expect(path.every((y) => y <= deepest + 1), isTrue, reason: 'thrown down the page');
    expect(jerk(path), lessThan(8));
    expect(asked, 1);
    await settle(tester, 30);
    expect(place(), closeTo(start, .01));
    await pull();
    expect(asked, 2, reason: 'and the next one works again');
    await settle(tester, 30);
    await close(tester);
  });

  testWidgets('a list follows the finger and settles without a jump', (tester) async {
    var asked = 0;
    await show(
      tester,
      Scaffold(
        body: RefreshPage(
          top: 47,
          onRefresh: () async => asked++,
          slivers: const [SliverToBoxAdapter(child: SizedBox(height: 300, child: Text('first')))],
        ),
      ),
    );
    final start = tester.getTopLeft(find.text('first')).dy;
    final p = await follow(tester, () => tester.getTopLeft(find.text('first')).dy);
    debugPrint('list: pulling ${jerk(p.drag)}, still ${p.still.last - p.still.first}, after ${jerk(p.after)}');
    expectSmooth(p);
    expect(asked, 1);
    expect(p.after.last, closeTo(start, .01));
    await close(tester);
  });

  testWidgets('on home the film and the cards move without a jump', (tester) async {
    final film = ValueNotifier<double>(0);
    await withServer(() async {
      await show(
        tester,
        HomeScreen(
          account: const Account(name: 'Me', age: '19', email: me),
          shift: film,
        ),
      );
      await settle(tester, 10);
      final p = await follow(tester, () => film.value);
      debugPrint('film: pulling ${jerk(p.drag)}, still ${p.still.last - p.still.first}, after ${jerk(p.after)}');
      expectSmooth(p);
      expect(p.after.last, closeTo(0, .01));
      await close(tester);
    }, (_) async => reply(<Object>[]));
  });

  testWidgets('a small pull changes its mind quietly', (tester) async {
    var asked = 0;
    await show(
      tester,
      Scaffold(
        body: RefreshPage(
          onRefresh: () async => asked++,
          slivers: const [SliverToBoxAdapter(child: SizedBox(height: 300, child: Text('first')))],
        ),
      ),
    );
    expectSmooth(await follow(tester, () => tester.getTopLeft(find.text('first')).dy, by: 80));
    expect(asked, 0);
    await close(tester);
  });
}
