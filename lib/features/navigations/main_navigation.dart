import 'package:flutter/material.dart';

import '../../core/language_controller.dart';
import '../../core/location_controller.dart';
import '../../l10n/app_localizations.dart';
import '../compass/screens/compass_screen.dart';
import '../level/screens/level_screen.dart';
import '../location/screens/location_screen.dart';
import '../settings/screens/settings_screen.dart';
import '../weather/screens/weather_screen.dart';
import '../weather/services/weather_service.dart';

class MainNavigation extends StatefulWidget {
  final LanguageController languageController;
  final LocationController? locationController;
  final WeatherService? weatherService;
  final bool autoFetchLocation;

  const MainNavigation({
    super.key,
    required this.languageController,
    this.locationController,
    this.weatherService,
    this.autoFetchLocation = true,
  });

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;

  late final LocationController _locationController =
      widget.locationController ?? LocationController();
  late final bool _ownsLocationController = widget.locationController == null;

  @override
  void initState() {
    super.initState();
    if (widget.autoFetchLocation) {
      _locationController.refreshLocation();
    }
  }

  @override
  void dispose() {
    if (_ownsLocationController) {
      _locationController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = AppLocalizations.of(context)!;

    final screens = [
      CompassScreen(locationController: _locationController),
      const LevelScreen(),
      WeatherScreen(
        locationController: _locationController,
        weatherService: widget.weatherService,
      ),
      LocationScreen(locationController: _locationController),
    ];

    final labels = [
      language.compass,
      language.level,
      language.weather,
      language.location,
    ];

    final icons = [
      Icons.explore_outlined,
      Icons.straighten,
      Icons.cloud_outlined,
      Icons.location_on_outlined,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          language.appName,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    languageController: widget.languageController,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(index: selectedIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF1C1E23),
        selectedIndex: selectedIndex,
        indicatorColor: const Color(0xFF493033),
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: List.generate(
          4,
          (index) => NavigationDestination(
            icon: Icon(icons[index]),
            selectedIcon: Icon(icons[index], color: const Color(0xFFEF4444)),
            label: labels[index],
          ),
        ),
      ),
    );
  }
}
