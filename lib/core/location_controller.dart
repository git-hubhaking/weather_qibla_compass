import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'constants/app_constants.dart';

enum LocationIssue {
  none,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unknownError,
}

/// Manages device GPS coordinates, reverse-geocoded place name, and live updates.
class LocationController extends ChangeNotifier {
  double _latitude = AppConstants.defaultLatitude;
  double _longitude = AppConstants.defaultLongitude;
  double? _accuracyMeters;
  double? _altitudeMeters;
  String _placeName = 'Dhaka, Bangladesh';
  DateTime? _lastUpdated;

  bool _isLoading = false;
  bool _hasGpsFix = false;
  bool _isLiveTracking = false;
  LocationIssue _issue = LocationIssue.none;
  String? _errorDetail;

  StreamSubscription<Position>? _positionSub;

  double get latitude => _latitude;
  double get longitude => _longitude;
  double? get accuracyMeters => _accuracyMeters;
  double? get altitudeMeters => _altitudeMeters;
  String get placeName => _placeName;
  DateTime? get lastUpdated => _lastUpdated;

  bool get isLoading => _isLoading;
  bool get hasGpsFix => _hasGpsFix;
  bool get isLiveTracking => _isLiveTracking;
  LocationIssue get issue => _issue;
  String? get errorDetail => _errorDetail;

  Future<bool> _ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _issue = LocationIssue.serviceDisabled;
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      _issue = LocationIssue.permissionDenied;
      return false;
    }

    if (permission == LocationPermission.deniedForever) {
      _issue = LocationIssue.permissionDeniedForever;
      return false;
    }

    _issue = LocationIssue.none;
    return true;
  }

  /// Requests a one-time high-accuracy GPS fix and resolves the place name.
  Future<void> refreshLocation() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorDetail = null;
    notifyListeners();

    try {
      final permitted = await _ensurePermission();
      if (!permitted) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      await _applyPosition(position);
    } catch (e) {
      _issue = LocationIssue.unknownError;
      _errorDetail = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Toggles continuous GPS tracking via a position stream.
  Future<void> toggleLiveTracking() async {
    if (_isLiveTracking) {
      await _positionSub?.cancel();
      _positionSub = null;
      _isLiveTracking = false;
      notifyListeners();
      return;
    }

    try {
      final permitted = await _ensurePermission();
      if (!permitted) {
        notifyListeners();
        return;
      }

      _isLiveTracking = true;
      notifyListeners();

      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen(
        (position) {
          _applyPosition(position);
        },
        onError: (Object err) {
          _issue = LocationIssue.unknownError;
          _errorDetail = err.toString();
          _isLiveTracking = false;
          notifyListeners();
        },
      );
    } catch (e) {
      _issue = LocationIssue.unknownError;
      _errorDetail = e.toString();
      _isLiveTracking = false;
      notifyListeners();
    }
  }

  Future<void> _applyPosition(Position position) async {
    _latitude = position.latitude;
    _longitude = position.longitude;
    _accuracyMeters = position.accuracy;
    _altitudeMeters = position.altitude;
    _hasGpsFix = true;
    _lastUpdated = DateTime.now();
    _issue = LocationIssue.none;
    _errorDetail = null;

    _placeName = await _resolvePlaceName(_latitude, _longitude);
    notifyListeners();
  }

  Future<String> _resolvePlaceName(double lat, double lng) async {
    if (!kIsWeb) {
      try {
        final placemarks = await Geocoding().placemarkFromCoordinates(lat, lng);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final parts = <String>[
            if ((p.locality ?? '').isNotEmpty) p.locality!,
            if ((p.administrativeArea ?? '').isNotEmpty &&
                p.administrativeArea != p.locality)
              p.administrativeArea!,
            if ((p.country ?? '').isNotEmpty) p.country!,
          ];
          if (parts.isNotEmpty) {
            return parts.join(', ');
          }
        }
      } catch (_) {
        // Fall back to formatted coordinates if geocoder is unavailable offline.
      }
    }
    return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
  }

  Future<void> openAppOrLocationSettings() async {
    if (_issue == LocationIssue.serviceDisabled) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }
}
