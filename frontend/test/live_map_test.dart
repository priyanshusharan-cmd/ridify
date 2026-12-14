import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridify/core/feature_flags.dart';
import 'package:ridify/widgets/themed_map_tile_layer.dart';

void main() {
  test('ride and profile actions are enabled on every platform', () {
    expect(FeatureFlags.showChatButton, isTrue);
    expect(FeatureFlags.showFlexibleRouteOptions, isTrue);
    expect(FeatureFlags.showVerifyAccountButton, isTrue);
  });

  for (final dark in [false, true]) {
    testWidgets('OSM tiles use the app theme (dark=$dark)', (tester) async {
      await tester.pumpWidget(Theme(
        data: dark ? ThemeData.dark() : ThemeData.light(),
        child: Builder(builder: (context) {
          final layer = const ThemedMapTileLayer().build(context) as TileLayer;
          expect(layer.urlTemplate, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
          expect(layer.tileBuilder != null, dark);
          expect(layer.maxNativeZoom, 19);
          layer.tileProvider.dispose();
          return const SizedBox.shrink();
        }),
      ));
    });
  }
}
