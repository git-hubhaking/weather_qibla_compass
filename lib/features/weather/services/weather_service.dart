import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_data.dart';

class WeatherService {
  final http.Client _client;

  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  Future<WeatherData> fetchWeather({
    required double latitude,
    required double longitude,
    required String locationName,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,pressure_msl,wind_speed_10m,weather_code,is_day',
      'hourly': 'temperature_2m,weather_code,is_day',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max',
      'timezone': 'auto',
      'forecast_days': '7',
    });

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Weather request failed (${response.statusCode})');
    }

    final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
    return WeatherData.fromOpenMeteoJson(jsonMap, locationName: locationName);
  }

  Future<List<CitySearchResult>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': trimmed,
      'count': '5',
      'language': 'en',
      'format': 'json',
    });

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('City search failed (${response.statusCode})');
    }

    final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
    final results = jsonMap['results'] as List<dynamic>?;
    if (results == null) return const [];

    return results
        .map((item) => CitySearchResult.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
