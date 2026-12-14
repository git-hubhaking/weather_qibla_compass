import 'package:flutter/material.dart';

class CitySearchResult {
  final String name;
  final String country;
  final String? admin1;
  final double latitude;
  final double longitude;

  const CitySearchResult({
    required this.name,
    required this.country,
    this.admin1,
    required this.latitude,
    required this.longitude,
  });

  String get displayName {
    final parts = <String>[
      name,
      if (admin1 != null && admin1!.isNotEmpty && admin1 != name) admin1!,
      if (country.isNotEmpty) country,
    ];
    return parts.join(', ');
  }

  factory CitySearchResult.fromJson(Map<String, dynamic> json) {
    return CitySearchResult(
      name: (json['name'] as String?) ?? '',
      country: (json['country'] as String?) ?? '',
      admin1: json['admin1'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }
}

class HourlyForecastItem {
  final DateTime time;
  final double temperature;
  final int weatherCode;
  final bool isDay;

  const HourlyForecastItem({
    required this.time,
    required this.temperature,
    required this.weatherCode,
    required this.isDay,
  });
}

class DailyForecastItem {
  final DateTime date;
  final int weatherCode;
  final double maxTemp;
  final double minTemp;
  final DateTime? sunrise;
  final DateTime? sunset;
  final double? uvIndexMax;

  const DailyForecastItem({
    required this.date,
    required this.weatherCode,
    required this.maxTemp,
    required this.minTemp,
    this.sunrise,
    this.sunset,
    this.uvIndexMax,
  });
}

class WeatherData {
  final String locationName;
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final double pressure;
  final int weatherCode;
  final bool isDay;
  final DateTime? sunrise;
  final DateTime? sunset;
  final double? uvIndex;
  final List<HourlyForecastItem> hourly;
  final List<DailyForecastItem> daily;

  const WeatherData({
    required this.locationName,
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.pressure,
    required this.weatherCode,
    required this.isDay,
    this.sunrise,
    this.sunset,
    this.uvIndex,
    required this.hourly,
    required this.daily,
  });

  factory WeatherData.fromOpenMeteoJson(
    Map<String, dynamic> json, {
    required String locationName,
  }) {
    final current = json['current'] as Map<String, dynamic>;
    final hourlyJson = json['hourly'] as Map<String, dynamic>?;
    final dailyJson = json['daily'] as Map<String, dynamic>?;

    final dailyItems = <DailyForecastItem>[];
    if (dailyJson != null) {
      final times = (dailyJson['time'] as List<dynamic>?) ?? const [];
      final codes = (dailyJson['weather_code'] as List<dynamic>?) ?? const [];
      final maxTemps =
          (dailyJson['temperature_2m_max'] as List<dynamic>?) ?? const [];
      final minTemps =
          (dailyJson['temperature_2m_min'] as List<dynamic>?) ?? const [];
      final sunrises = (dailyJson['sunrise'] as List<dynamic>?) ?? const [];
      final sunsets = (dailyJson['sunset'] as List<dynamic>?) ?? const [];
      final uvs = (dailyJson['uv_index_max'] as List<dynamic>?) ?? const [];

      for (int i = 0; i < times.length; i++) {
        dailyItems.add(
          DailyForecastItem(
            date: DateTime.parse(times[i] as String),
            weatherCode: i < codes.length ? (codes[i] as num).toInt() : 0,
            maxTemp: i < maxTemps.length
                ? (maxTemps[i] as num).toDouble()
                : 0.0,
            minTemp: i < minTemps.length
                ? (minTemps[i] as num).toDouble()
                : 0.0,
            sunrise: i < sunrises.length
                ? DateTime.tryParse(sunrises[i] as String)
                : null,
            sunset: i < sunsets.length
                ? DateTime.tryParse(sunsets[i] as String)
                : null,
            uvIndexMax: i < uvs.length && uvs[i] != null
                ? (uvs[i] as num).toDouble()
                : null,
          ),
        );
      }
    }

    final hourlyItems = <HourlyForecastItem>[];
    if (hourlyJson != null) {
      final times = (hourlyJson['time'] as List<dynamic>?) ?? const [];
      final temps = (hourlyJson['temperature_2m'] as List<dynamic>?) ?? const [];
      final codes = (hourlyJson['weather_code'] as List<dynamic>?) ?? const [];
      final isDays = (hourlyJson['is_day'] as List<dynamic>?) ?? const [];

      final now = DateTime.now();
      for (int i = 0; i < times.length; i++) {
        final dt = DateTime.parse(times[i] as String);
        if (dt.isBefore(now.subtract(const Duration(hours: 1)))) {
          continue;
        }
        hourlyItems.add(
          HourlyForecastItem(
            time: dt,
            temperature: i < temps.length ? (temps[i] as num).toDouble() : 0.0,
            weatherCode: i < codes.length ? (codes[i] as num).toInt() : 0,
            isDay: i < isDays.length ? (isDays[i] as num).toInt() == 1 : true,
          ),
        );
        if (hourlyItems.length >= 12) break;
      }
    }

    final today = dailyItems.isNotEmpty ? dailyItems.first : null;

    return WeatherData(
      locationName: locationName,
      temperature: (current['temperature_2m'] as num).toDouble(),
      feelsLike: (current['apparent_temperature'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num).toInt(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
      pressure: (current['pressure_msl'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      isDay: (current['is_day'] as num?)?.toInt() == 1,
      sunrise: today?.sunrise,
      sunset: today?.sunset,
      uvIndex: today?.uvIndexMax,
      hourly: hourlyItems,
      daily: dailyItems,
    );
  }

  static IconData iconForCode(int code, {bool isDay = true}) {
    if (code == 0) {
      return isDay ? Icons.wb_sunny : Icons.nights_stay;
    }
    if (code <= 3) {
      return isDay ? Icons.wb_cloudy : Icons.cloud;
    }
    if (code == 45 || code == 48) {
      return Icons.foggy;
    }
    if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) {
      return Icons.grain;
    }
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
      return Icons.ac_unit;
    }
    if (code >= 95) {
      return Icons.thunderstorm;
    }
    return Icons.cloud;
  }

  static String descriptionForCode(int code, {bool isBangla = false}) {
    if (code == 0) return isBangla ? 'পরিষ্কার আকাশ' : 'Clear sky';
    if (code == 1 || code == 2) {
      return isBangla ? 'আংশিক মেঘলা' : 'Partly cloudy';
    }
    if (code == 3) return isBangla ? 'মেঘলা' : 'Overcast';
    if (code == 45 || code == 48) return isBangla ? 'কুয়াশা' : 'Foggy';
    if (code >= 51 && code <= 57) return isBangla ? 'গুঁড়ি গুঁড়ি বৃষ্টি' : 'Drizzle';
    if (code >= 61 && code <= 67) return isBangla ? 'বৃষ্টি' : 'Rain';
    if (code >= 71 && code <= 77) return isBangla ? 'তুষারপাত' : 'Snow';
    if (code >= 80 && code <= 82) return isBangla ? 'হালকা/মাঝারি বৃষ্টি' : 'Rain showers';
    if (code >= 95) return isBangla ? 'বজ্রবৃষ্টি' : 'Thunderstorm';
    return isBangla ? 'মেঘলা' : 'Cloudy';
  }
}
