import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/location_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../models/weather_data.dart';
import '../services/weather_service.dart';

class WeatherScreen extends StatefulWidget {
  final LocationController locationController;
  final WeatherService? weatherService;

  const WeatherScreen({
    super.key,
    required this.locationController,
    this.weatherService,
  });

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  late final WeatherService _weatherService =
      widget.weatherService ?? WeatherService();
  final TextEditingController _searchController = TextEditingController();

  WeatherData? _weather;
  List<CitySearchResult> _searchResults = const [];
  bool _isLoading = false;
  bool _isSearching = false;
  String? _error;
  CitySearchResult? _selectedCity;

  double? _lastGpsLat;
  double? _lastGpsLng;

  @override
  void initState() {
    super.initState();
    _lastGpsLat = widget.locationController.latitude;
    _lastGpsLng = widget.locationController.longitude;
    widget.locationController.addListener(_onLocationChanged);
    _loadWeatherForCurrentTarget();
  }

  void _onLocationChanged() {
    if (_selectedCity != null) return;
    final newLat = widget.locationController.latitude;
    final newLng = widget.locationController.longitude;
    if (newLat != _lastGpsLat || newLng != _lastGpsLng) {
      _lastGpsLat = newLat;
      _lastGpsLng = newLng;
      _loadWeatherForCurrentTarget();
    }
  }

  Future<void> _loadWeatherForCurrentTarget() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final lat = _selectedCity?.latitude ?? widget.locationController.latitude;
    final lng = _selectedCity?.longitude ?? widget.locationController.longitude;
    final label =
        _selectedCity?.displayName ?? widget.locationController.placeName;

    try {
      final data = await _weatherService.fetchWeather(
        latitude: lat,
        longitude: lng,
        locationName: label,
      );
      if (!mounted) return;
      setState(() {
        _weather = data;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _searchCity(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() => _searchResults = const []);
      return;
    }

    setState(() {
      _isSearching = true;
      _error = null;
    });

    try {
      final results = await _weatherService.searchCities(trimmed);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        if (results.isEmpty) {
          _error = AppLocalizations.of(context)!.cityNotFound;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _useGpsLocation() async {
    setState(() {
      _selectedCity = null;
      _searchResults = const [];
      _searchController.clear();
    });
    await widget.locationController.refreshLocation();
    await _loadWeatherForCurrentTarget();
  }

  @override
  void dispose() {
    widget.locationController.removeListener(_onLocationChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context)!;
    final isBangla = Localizations.localeOf(context).languageCode == 'bn';

    return RefreshIndicator(
      onRefresh: _loadWeatherForCurrentTarget,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search bar + GPS button
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _searchCity,
                    decoration: InputDecoration(
                      hintText: lang.searchCity,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : (_searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchResults = const []);
                                    },
                                  )
                                : null),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  tooltip: lang.useGpsLocation,
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.surface,
                    foregroundColor: AppTheme.primary,
                    padding: const EdgeInsets.all(14),
                  ),
                  onPressed: _useGpsLocation,
                  icon: const Icon(Icons.my_location),
                ),
              ],
            ),

            // Search results dropdown list
            if (_searchResults.isNotEmpty) ...[
              const SizedBox(height: 10),
              Material(
                color: AppTheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: _searchResults.map((city) {
                    return ListTile(
                      leading: const Icon(
                        Icons.location_city,
                        color: AppTheme.primary,
                      ),
                      title: Text(city.displayName),
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        setState(() {
                          _selectedCity = city;
                          _searchResults = const [];
                          _searchController.text = city.name;
                        });
                        _loadWeatherForCurrentTarget();
                      },
                    );
                  }).toList(),
                ),
              ),
            ],

            const SizedBox(height: 18),

            if (_isLoading && _weather == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _weather == null)
              _WeatherErrorCard(
                message: lang.weatherError,
                retryLabel: lang.tryAgain,
                onRetry: _loadWeatherForCurrentTarget,
              )
            else if (_weather != null) ...[
              if (_error != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              _CurrentWeatherCard(weather: _weather!, lang: lang, isBangla: isBangla),
              const SizedBox(height: 16),
              _MetricsGrid(weather: _weather!, lang: lang),
              const SizedBox(height: 20),
              Text(
                lang.hourlyForecast,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _HourlyForecastStrip(items: _weather!.hourly),
              const SizedBox(height: 20),
              Text(
                lang.dailyForecast,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _DailyForecastList(
                items: _weather!.daily,
                isBangla: isBangla,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CurrentWeatherCard extends StatelessWidget {
  final WeatherData weather;
  final AppLocalizations lang;
  final bool isBangla;

  const _CurrentWeatherCard({
    required this.weather,
    required this.lang,
    required this.isBangla,
  });

  @override
  Widget build(BuildContext context) {
    final condition = WeatherData.descriptionForCode(
      weather.weatherCode,
      isBangla: isBangla,
    );

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.place, color: AppTheme.primary, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  weather.locationName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${weather.temperature.round()}°C',
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    condition,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.secondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${lang.feelsLike}: ${weather.feelsLike.round()}°C',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.secondary,
                    ),
                  ),
                ],
              ),
              Icon(
                WeatherData.iconForCode(
                  weather.weatherCode,
                  isDay: weather.isDay,
                ),
                size: 64,
                color: AppTheme.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  final WeatherData weather;
  final AppLocalizations lang;

  const _MetricsGrid({required this.weather, required this.lang});

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat.Hm();

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.9,
      children: [
        _WeatherStatTile(
          icon: Icons.water_drop_outlined,
          label: lang.humidity,
          value: '${weather.humidity}%',
        ),
        _WeatherStatTile(
          icon: Icons.air,
          label: lang.windSpeed,
          value: '${weather.windSpeed.toStringAsFixed(1)} km/h',
        ),
        _WeatherStatTile(
          icon: Icons.speed,
          label: lang.pressure,
          value: '${weather.pressure.round()} hPa',
        ),
        _WeatherStatTile(
          icon: Icons.wb_sunny_outlined,
          label: lang.uvIndex,
          value: weather.uvIndex != null
              ? weather.uvIndex!.toStringAsFixed(1)
              : '--',
        ),
        _WeatherStatTile(
          icon: Icons.wb_twilight,
          label: lang.sunrise,
          value: weather.sunrise != null
              ? timeFmt.format(weather.sunrise!)
              : '--',
        ),
        _WeatherStatTile(
          icon: Icons.nights_stay_outlined,
          label: lang.sunset,
          value: weather.sunset != null
              ? timeFmt.format(weather.sunset!)
              : '--',
        ),
      ],
    );
  }
}

class _WeatherStatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _WeatherStatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppTheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.secondary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _HourlyForecastStrip extends StatelessWidget {
  final List<HourlyForecastItem> items;

  const _HourlyForecastStrip({required this.items});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat.Hm();

    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          return Container(
            width: 76,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  fmt.format(item.time),
                  style: const TextStyle(
                    color: AppTheme.secondary,
                    fontSize: 12,
                  ),
                ),
                Icon(
                  WeatherData.iconForCode(
                    item.weatherCode,
                    isDay: item.isDay,
                  ),
                  color: AppTheme.primary,
                  size: 24,
                ),
                Text(
                  '${item.temperature.round()}°',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DailyForecastList extends StatelessWidget {
  final List<DailyForecastItem> items;
  final bool isBangla;

  const _DailyForecastList({required this.items, required this.isBangla});

  @override
  Widget build(BuildContext context) {
    final dayFmt = DateFormat.E(isBangla ? 'bn' : 'en');

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: items.map((day) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  child: Text(
                    dayFmt.format(day.date),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  WeatherData.iconForCode(day.weatherCode),
                  color: AppTheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    WeatherData.descriptionForCode(
                      day.weatherCode,
                      isBangla: isBangla,
                    ),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.secondary,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  '${day.minTemp.round()}° / ${day.maxTemp.round()}°',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _WeatherErrorCard extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  const _WeatherErrorCard({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, size: 40, color: AppTheme.primary),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(retryLabel),
          ),
        ],
      ),
    );
  }
}
