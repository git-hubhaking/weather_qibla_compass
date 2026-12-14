import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/language_controller.dart';
import 'core/location_controller.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'features/navigations/main_navigation.dart';
import 'features/weather/services/weather_service.dart';

class WeatherQiblaCompassApp extends StatelessWidget {
  final LanguageController languageController;
  final LocationController? locationController;
  final WeatherService? weatherService;
  final bool autoFetchLocation;

  const WeatherQiblaCompassApp({
    super.key,
    required this.languageController,
    this.locationController,
    this.weatherService,
    this.autoFetchLocation = true,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: languageController,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) =>
              AppLocalizations.of(context)?.appName ?? 'Weather Qibla Compass',

          theme: AppTheme.darkTheme,

          locale: languageController.locale,

          supportedLocales: const [Locale('en'), Locale('bn')],

          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          home: MainNavigation(
            languageController: languageController,
            locationController: locationController,
            weatherService: weatherService,
            autoFetchLocation: autoFetchLocation,
          ),
        );
      },
    );
  }
}
