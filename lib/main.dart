import 'package:flutter/material.dart';

import 'app.dart';
import 'core/language_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final languageController = LanguageController();

  await languageController.loadLanguage();

  runApp(WeatherQiblaCompassApp(languageController: languageController));
}
