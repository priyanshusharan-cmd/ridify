import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';

/// Use the same OSM tiles in both themes. Filter only the map, never
/// the route, pins or controls. Invert luminance but retain color differences.
class ThemedMapTileLayer extends StatelessWidget {
  const ThemedMapTileLayer({super.key});

  static const night = ColorFilter.matrix([
     0.28, -0.96, -0.10, 0, 224,
    -0.28, -0.40, -0.10, 0, 230,
    -0.28, -0.96,  0.46, 0, 238,
     0,     0,     0,    1,   0,
  ]);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      maxNativeZoom: 19,
      maxZoom: 20,
      userAgentPackageName: 'Ridify (ridify.onrender.com)',
      tileProvider: CancellableNetworkTileProvider(),
      tileBuilder: dark
          ? (context, tile, image) => ColorFiltered(colorFilter: night, child: tile)
          : null,
    );
  }
}

class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: (isDark ? Colors.black : Colors.white).withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          '© OpenStreetMap contributors',
          style: TextStyle(fontSize: 10, color: isDark ? Colors.white : Colors.black87),
        ),
      ),
    );
  }
}
