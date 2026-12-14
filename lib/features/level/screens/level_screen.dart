import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../utils/level_math.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key});

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  StreamSubscription<AccelerometerEvent>? _accelSub;

  double _rawPitch = 0;
  double _rawRoll = 0;
  double _pitchOffset = 0;
  double _rollOffset = 0;
  bool _sensorAvailable = true;

  @override
  void initState() {
    super.initState();
    _initSensor();
  }

  void _initSensor() {
    if (kIsWeb) {
      _sensorAvailable = false;
      return;
    }

    try {
      _accelSub = accelerometerEventStream().listen(
        (event) {
          if (!mounted) return;
          final reading = LevelMath.fromAccelerometer(
            event.x,
            event.y,
            event.z,
          );
          const smoothing = 0.2;
          setState(() {
            _sensorAvailable = true;
            _rawPitch =
                _rawPitch + smoothing * (reading.pitchDegrees - _rawPitch);
            _rawRoll = _rawRoll + smoothing * (reading.rollDegrees - _rawRoll);
          });
        },
        onError: (_) {
          if (!mounted) return;
          setState(() => _sensorAvailable = false);
        },
      );
    } catch (_) {
      _sensorAvailable = false;
    }
  }

  void _calibrateZero() {
    setState(() {
      _pitchOffset = _rawPitch;
      _rollOffset = _rawRoll;
    });
  }

  void _resetCalibration() {
    setState(() {
      _pitchOffset = 0;
      _rollOffset = 0;
    });
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context)!;
    final pitch = _rawPitch - _pitchOffset;
    final roll = _rawRoll - _rollOffset;
    final reading = LevelReading(pitchDegrees: pitch, rollDegrees: roll);
    final isLevel = reading.isLevel();

    final statusColor = isLevel ? const Color(0xFF22C55E) : AppTheme.primary;

    // Map [-45, 45] degrees to [-1.0, 1.0] offset inside the circular spirit level.
    final normX = (-roll / 45.0).clamp(-1.0, 1.0);
    final normY = (pitch / 45.0).clamp(-1.0, 1.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Header status card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            ),
            child: Row(
              children: [
                Icon(Icons.straighten, color: statusColor, size: 32),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.digitalLevel,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isLevel ? lang.surfaceLevel : lang.surfaceTilted,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 26),

          // Bullseye Bubble Level
          Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surface,
              border: Border.all(color: statusColor, width: 3),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxRadius = constraints.maxWidth / 2 - 28;
                final dx = normX * maxRadius;
                final dy = normY * maxRadius;

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Crosshair lines
                    Container(
                      width: double.infinity,
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    Container(
                      width: 1,
                      height: double.infinity,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    // Target inner circle
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                    ),
                    // Moving bubble
                    Transform.translate(
                      offset: Offset(dx, dy),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor.withValues(alpha: 0.85),
                          boxShadow: [
                            BoxShadow(
                              color: statusColor.withValues(alpha: 0.45),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 24),

          // Pitch & Roll Angle Cards
          Row(
            children: [
              Expanded(
                child: _AngleCard(
                  label: lang.pitch,
                  angle: pitch,
                  accentColor: statusColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AngleCard(
                  label: lang.roll,
                  angle: roll,
                  accentColor: statusColor,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Calibrate & Reset buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _calibrateZero,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.center_focus_strong),
                  label: Text(lang.calibrateZero),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: (_pitchOffset != 0 || _rollOffset != 0)
                    ? _resetCalibration
                    : null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.restart_alt),
                label: Text(lang.resetCalibration),
              ),
            ],
          ),

          if (!_sensorAvailable) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppTheme.secondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      lang.sensorUnavailable,
                      style: const TextStyle(
                        color: AppTheme.secondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AngleCard extends StatelessWidget {
  final String label;
  final double angle;
  final Color accentColor;

  const _AngleCard({
    required this.label,
    required this.angle,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.secondary, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            '${angle.toStringAsFixed(1)}°',
            style: TextStyle(
              color: accentColor,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
