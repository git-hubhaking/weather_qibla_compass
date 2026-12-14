import 'dart:math' as math;

class LevelReading {
  final double pitchDegrees;
  final double rollDegrees;

  const LevelReading({required this.pitchDegrees, required this.rollDegrees});

  bool isLevel({double toleranceDegrees = 1.5}) {
    return pitchDegrees.abs() <= toleranceDegrees &&
        rollDegrees.abs() <= toleranceDegrees;
  }
}

class LevelMath {
  /// Converts raw accelerometer m/s^2 values into pitch & roll in degrees.
  static LevelReading fromAccelerometer(double x, double y, double z) {
    final rollRad = math.atan2(x, math.sqrt(y * y + z * z));
    final pitchRad = math.atan2(y, math.sqrt(x * x + z * z));

    return LevelReading(
      pitchDegrees: pitchRad * 180.0 / math.pi,
      rollDegrees: rollRad * 180.0 / math.pi,
    );
  }
}
