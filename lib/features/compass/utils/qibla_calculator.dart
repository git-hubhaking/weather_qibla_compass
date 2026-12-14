import 'dart:math' as math;

import '../../../core/constants/app_constants.dart';

class QiblaCalculator {
  static double _toRadians(double degrees) => degrees * math.pi / 180.0;
  static double _toDegrees(double radians) => radians * 180.0 / math.pi;

  /// Returns clockwise bearing in degrees [0, 360) from North to the Kaaba.
  static double calculateBearing(double latitude, double longitude) {
    final lat1 = _toRadians(latitude);
    final lon1 = _toRadians(longitude);
    final lat2 = _toRadians(AppConstants.kaabaLatitude);
    final lon2 = _toRadians(AppConstants.kaabaLongitude);

    final dLon = lon2 - lon1;
    final y = math.sin(dLon) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);

    final bearing = _toDegrees(math.atan2(y, x));
    return (bearing + 360.0) % 360.0;
  }

  /// Returns great-circle distance to the Kaaba in kilometers (Haversine).
  static double distanceToKaabaKm(double latitude, double longitude) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRadians(AppConstants.kaabaLatitude - latitude);
    final dLon = _toRadians(AppConstants.kaabaLongitude - longitude);

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(latitude)) *
            math.cos(_toRadians(AppConstants.kaabaLatitude)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  /// Signed shortest turn angle in degrees [-180, 180].
  /// Positive means turn right (clockwise); negative means turn left.
  static double shortestTurnDelta(double currentHeading, double targetBearing) {
    final diff = (targetBearing - currentHeading + 540.0) % 360.0 - 180.0;
    return diff;
  }

  static String cardinalDirection(double degrees) {
    const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final normalized = (degrees % 360 + 360) % 360;
    final index = ((normalized + 22.5) ~/ 45) % 8;
    return directions[index];
  }
}
