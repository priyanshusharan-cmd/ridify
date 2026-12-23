import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'place_search_service.dart';

class LocationService {
  /// True when location is switched on and we may use it. Asks if needed.
  static Future<bool> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  static Future<Position?> getCurrentPosition() async {
    try {
      if (!await ensurePermission()) return null;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      // No fix in time, e.g. indoors: a recent position is better than none.
      return getLastKnownPosition();
    }
  }

  static Future<Position?> getLastKnownPosition() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (e) {
      return null;
    }
  }

  static Future<String?> reverseGeocode(double lat, double lng) async {
    // The user is near this point, so rank nearby places first in search
    PlaceSearchService.setBias(lat, lng);
    try {
      final url = "https://nominatim.openstreetmap.org/reverse?format=json&accept-language=en&lat=$lat&lon=$lng";
      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'Ridify-App/1.0'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['display_name'];
      }
    } catch (e) {
      // Ignore errors
    }
    return null;
  }

  static Future<Map<String, dynamic>?> fetchOsrmRoute(
    double pickupLng, 
    double pickupLat, 
    double destLng, 
    double destLat, 
    {String overview = 'full'}
  ) async {
    // Note: This uses the public OSRM demo server which has usage limits.
    // In production, you should host your own OSRM instance.
    try {
      final url = "https://router.project-osrm.org/route/v1/driving/"
          "$pickupLng,$pickupLat;$destLng,$destLat"
          "?geometries=geojson&overview=$overview";
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          return data['routes'][0];
        }
      }
    } catch (e) {
      // Ignore errors
    }
    return null;
  }

  /// Driving route through several points, in order.
  /// [points] are `[lng, lat]` pairs (start, stops..., end). Returns the first OSRM route.
  static Future<Map<String, dynamic>?> fetchOsrmRouteVia(
    List<List<double>> points, {
    String overview = 'simplified',
  }) async {
    if (points.length < 2) return null;
    try {
      final coords = points.map((p) => '${p[0]},${p[1]}').join(';');
      final url = "https://router.project-osrm.org/route/v1/driving/$coords"
          "?geometries=geojson&overview=$overview";
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          return data['routes'][0];
        }
      }
    } catch (e) {
      // Ignore errors
    }
    return null;
  }

  static Stream<Position> getPositionStream({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilter = 10,
  }) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
      ),
    );
  }

  /// The driver's position during a ride. Keeps going while they use a
  /// navigation app or the screen is off, so riders don't lose the car.
  static Stream<Position> getDriverPositionStream() {
    const distanceFilter = 10;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return Geolocator.getPositionStream(
        locationSettings: AppleSettings(
          accuracy: LocationAccuracy.high,
          activityType: ActivityType.automotiveNavigation,
          distanceFilter: distanceFilter,
          pauseLocationUpdatesAutomatically: false,
          allowBackgroundLocationUpdates: true,
          showBackgroundLocationIndicator: true,
        ),
      );
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilter,
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'Ride in progress',
            notificationText: 'Your riders can see your car on the live map.',
            enableWakeLock: true,
          ),
        ),
      );
    }
    return getPositionStream(distanceFilter: distanceFilter);
  }
}
