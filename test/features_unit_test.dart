import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:weather_qibla_compass/core/constants/app_constants.dart';
import 'package:weather_qibla_compass/features/compass/utils/qibla_calculator.dart';
import 'package:weather_qibla_compass/features/level/utils/level_math.dart';
import 'package:weather_qibla_compass/features/weather/models/weather_data.dart';

void main() {
  group('QiblaCalculator', () {
    test('calculates expected bearing and distance from Dhaka', () {
      final bearing = QiblaCalculator.calculateBearing(
        AppConstants.defaultLatitude,
        AppConstants.defaultLongitude,
      );
      final distance = QiblaCalculator.distanceToKaabaKm(
        AppConstants.defaultLatitude,
        AppConstants.defaultLongitude,
      );

      expect(bearing, closeTo(277.6, 1.0));
      expect(distance, closeTo(5170, 50));
      expect(QiblaCalculator.cardinalDirection(bearing), 'W');
    });

    test('computes shortest turn delta across 0/360 wrap-around', () {
      expect(QiblaCalculator.shortestTurnDelta(350, 10), closeTo(20, 0.001));
      expect(QiblaCalculator.shortestTurnDelta(10, 350), closeTo(-20, 0.001));
    });
  });

  group('LevelMath', () {
    test('detects flat surface within tolerance', () {
      final reading = LevelMath.fromAccelerometer(0.0, 0.0, 9.81);
      expect(reading.pitchDegrees, closeTo(0.0, 0.1));
      expect(reading.rollDegrees, closeTo(0.0, 0.1));
      expect(reading.isLevel(), isTrue);
    });

    test('detects tilted surface outside tolerance', () {
      final reading = LevelMath.fromAccelerometer(4.9, 0.0, 8.5);
      expect(reading.rollDegrees.abs(), greaterThan(20.0));
      expect(reading.isLevel(), isFalse);
    });
  });

  group('WeatherData', () {
    test('parses Open-Meteo response cleanly', () {
      final nowIso = DateTime.now().add(const Duration(hours: 1)).toIso8601String();
      final payload = jsonDecode('''
      {
        "current": {
          "temperature_2m": 29.4,
          "relative_humidity_2m": 68,
          "apparent_temperature": 32.1,
          "pressure_msl": 1009.5,
          "wind_speed_10m": 12.3,
          "weather_code": 1,
          "is_day": 1
        },
        "hourly": {
          "time": ["$nowIso"],
          "temperature_2m": [28.0],
          "weather_code": [2],
          "is_day": [1]
        },
        "daily": {
          "time": ["2026-12-14"],
          "weather_code": [1],
          "temperature_2m_max": [31.0],
          "temperature_2m_min": [21.0],
          "sunrise": ["2026-12-14T06:32"],
          "sunset": ["2026-12-14T17:14"],
          "uv_index_max": [6.5]
        }
      }
      ''') as Map<String, dynamic>;

      final weather = WeatherData.fromOpenMeteoJson(
        payload,
        locationName: 'Dhaka, Bangladesh',
      );

      expect(weather.locationName, 'Dhaka, Bangladesh');
      expect(weather.temperature, 29.4);
      expect(weather.humidity, 68);
      expect(weather.hourly.length, 1);
      expect(weather.daily.length, 1);
      expect(weather.uvIndex, 6.5);
    });
  });
}
