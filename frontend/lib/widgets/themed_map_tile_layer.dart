import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';

/// Base map that follows the app theme.
///
/// Light: the standard OpenStreetMap style (unchanged from before).
/// Dark: CARTO "Dark Matter", a free, key-less dark basemap built on OSM data.
/// Keyed on brightness so switching the app theme swaps tiles immediately.
class ThemedMapTileLayer extends StatelessWidget {
  const ThemedMapTileLayer({super.key});

  static const _userAgent = 'com.example.ridify';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return TileLayer(
        key: const ValueKey('tiles-dark'),
        urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
        subdomains: const ['a', 'b', 'c', 'd'],
        retinaMode: RetinaMode.isHighDensity(context),
        maxZoom: 20,
        userAgentPackageName: _userAgent,
        tileProvider: CancellableNetworkTileProvider(),
      );
    }
    return TileLayer(
      key: const ValueKey('tiles-light'),
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: _userAgent,
      tileProvider: CancellableNetworkTileProvider(),
    );
  }
}

/// Small "© OpenStreetMap · © CARTO" credit, required by both tile providers.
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
          isDark ? '© OpenStreetMap · © CARTO' : '© OpenStreetMap',
          style: TextStyle(fontSize: 9, color: isDark ? Colors.white60 : Colors.black54),
        ),
      ),
    );
  }
}
