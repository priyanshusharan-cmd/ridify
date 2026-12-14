import 'dart:convert';
import 'package:http/http.dart' as http;

/// Broad weather families, used to pick the icon animation.
enum WeatherKind { clear, partlyCloudy, cloudy, fog, drizzle, rain, snow, thunder }

class WeatherNow {
  final double temperatureC;
  final double feelsLikeC;
  final double windKmh;
  final int humidity;
  final int code;
  final bool isDay;

  const WeatherNow({
    required this.temperatureC,
    required this.feelsLikeC,
    required this.windKmh,
    required this.humidity,
    required this.code,
    required this.isDay,
  });

  /// WMO weather interpretation codes (used by Open-Meteo).
  WeatherKind get kind {
    if (code == 0 || code == 1) return WeatherKind.clear;
    if (code == 2) return WeatherKind.partlyCloudy;
    if (code == 3) return WeatherKind.cloudy;
    if (code == 45 || code == 48) return WeatherKind.fog;
    if (code >= 51 && code <= 57) return WeatherKind.drizzle;
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return WeatherKind.rain;
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) return WeatherKind.snow;
    if (code >= 95) return WeatherKind.thunder;
    return WeatherKind.cloudy;
  }

  String get label {
    switch (code) {
      case 0: return isDay ? 'Sunny' : 'Clear';
      case 1: return 'Mostly clear';
      case 2: return 'Partly cloudy';
      case 3: return 'Overcast';
      case 45: case 48: return 'Foggy';
      case 51: case 53: case 55: return 'Drizzle';
      case 56: case 57: return 'Freezing drizzle';
      case 61: case 63: return 'Rain';
      case 65: return 'Heavy rain';
      case 66: case 67: return 'Freezing rain';
      case 71: case 73: case 75: case 77: return 'Snow';
      case 80: case 81: return 'Showers';
      case 82: return 'Heavy showers';
      case 85: case 86: return 'Snow showers';
      case 95: return 'Thunderstorm';
      case 96: case 99: return 'Storm with hail';
      default: return 'Cloudy';
    }
  }
}

/// Current conditions from Open-Meteo (free, no API key).
class WeatherService {
  static Future<WeatherNow?> fetch(double lat, double lng) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat.toStringAsFixed(3),
      'longitude': lng.toStringAsFixed(3),
      'current': 'temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m',
      'timezone': 'auto',
    });
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final c = (jsonDecode(res.body) as Map<String, dynamic>)['current'] as Map<String, dynamic>?;
      if (c == null) return null;
      return WeatherNow(
        temperatureC: (c['temperature_2m'] as num).toDouble(),
        feelsLikeC: (c['apparent_temperature'] as num?)?.toDouble() ?? (c['temperature_2m'] as num).toDouble(),
        windKmh: (c['wind_speed_10m'] as num?)?.toDouble() ?? 0,
        humidity: (c['relative_humidity_2m'] as num?)?.toInt() ?? 0,
        code: (c['weather_code'] as num?)?.toInt() ?? 3,
        isDay: (c['is_day'] as num?)?.toInt() != 0,
      );
    } catch (_) {
      return null;
    }
  }
}
