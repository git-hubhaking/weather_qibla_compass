import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:weather_qibla_compass/app.dart';
import 'package:weather_qibla_compass/core/language_controller.dart';
import 'package:weather_qibla_compass/features/weather/services/weather_service.dart';

WeatherService _buildMockWeatherService() {
  final nowIso = DateTime.now().add(const Duration(hours: 1)).toIso8601String();
  final body = jsonEncode({
    'current': {
      'temperature_2m': 28.0,
      'relative_humidity_2m': 70,
      'apparent_temperature': 30.0,
      'pressure_msl': 1010.0,
      'wind_speed_10m': 10.0,
      'weather_code': 0,
      'is_day': 1,
    },
    'hourly': {
      'time': [nowIso],
      'temperature_2m': [28.0],
      'weather_code': [0],
      'is_day': [1],
    },
    'daily': {
      'time': ['2026-12-14'],
      'weather_code': [0],
      'temperature_2m_max': [30.0],
      'temperature_2m_min': [20.0],
      'sunrise': ['2026-12-14T06:30'],
      'sunset': ['2026-12-14T17:15'],
      'uv_index_max': [5.0],
    },
  });

  return WeatherService(
    client: MockClient((request) async => http.Response(body, 200)),
  );
}

void main() {
  testWidgets('App renders all four navigation tabs and weather data', (
    WidgetTester tester,
  ) async {
    final languageController = LanguageController();

    await tester.pumpWidget(
      WeatherQiblaCompassApp(
        languageController: languageController,
        weatherService: _buildMockWeatherService(),
        autoFetchLocation: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Weather Qibla Compass'), findsOneWidget);
    expect(find.text('Compass'), findsWidgets);
    expect(find.text('Level'), findsWidgets);
    expect(find.text('Weather'), findsWidgets);
    expect(find.text('Location'), findsWidgets);

    // Switch to Weather tab and verify mocked weather renders.
    await tester.tap(find.text('Weather').last);
    await tester.pumpAndSettle();
    expect(find.text('28°C'), findsOneWidget);

    // Switch to Level tab and verify level UI renders.
    await tester.tap(find.text('Level').last);
    await tester.pumpAndSettle();
    expect(find.text('Digital Level'), findsOneWidget);

    // Switch to Location tab and verify coordinates render.
    await tester.tap(find.text('Location').last);
    await tester.pumpAndSettle();
    expect(find.text('Current Location'), findsOneWidget);
  });
}
