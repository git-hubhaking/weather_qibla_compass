import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';

import '../../../core/location_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../utils/qibla_calculator.dart';

class CompassScreen extends StatefulWidget {
  final LocationController locationController;

  const CompassScreen({super.key, required this.locationController});

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> {
  StreamSubscription<CompassEvent>? _compassSub;
  double? _heading;
  bool _sensorAvailable = true;

  @override
  void initState() {
    super.initState();
    _initCompass();
  }

  void _initCompass() {
    if (kIsWeb) {
      _sensorAvailable = false;
      return;
    }

    try {
      final stream = FlutterCompass.events;
      if (stream == null) {
        _sensorAvailable = false;
        return;
      }

      _compassSub = stream.listen(
        (event) {
          if (!mounted) return;
          if (event.heading == null) {
            setState(() {
              _sensorAvailable = false;
              _heading = null;
            });
            return;
          }
          setState(() {
            _sensorAvailable = true;
            _heading = (event.heading! + 360) % 360;
          });
        },
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _sensorAvailable = false;
            _heading = null;
          });
        },
      );
    } catch (_) {
      _sensorAvailable = false;
    }
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context)!;

    return AnimatedBuilder(
      animation: widget.locationController,
      builder: (context, _) {
        final lat = widget.locationController.latitude;
        final lng = widget.locationController.longitude;
        final qiblaBearing = QiblaCalculator.calculateBearing(lat, lng);
        final distanceKm = QiblaCalculator.distanceToKaabaKm(lat, lng);

        final currentHeading = _heading;
        final delta = currentHeading != null
            ? QiblaCalculator.shortestTurnDelta(currentHeading, qiblaBearing)
            : null;
        final isAligned = delta != null && delta.abs() <= 3.0;

        final activeColor = isAligned
            ? const Color(0xFF22C55E)
            : AppTheme.primary;

        final dialRotationRad = currentHeading != null
            ? -currentHeading * math.pi / 180.0
            : 0.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Location header card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.mosque, color: activeColor, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.qiblaDirection,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.locationController.hasGpsFix
                                ? widget.locationController.placeName
                                : lang.usingDefaultLocation,
                            style: const TextStyle(
                              color: AppTheme.secondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: lang.refreshLocation,
                      onPressed: widget.locationController.isLoading
                          ? null
                          : widget.locationController.refreshLocation,
                      icon: widget.locationController.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Alignment status pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: activeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: activeColor.withValues(alpha: 0.5)),
                ),
                child: Text(
                  _statusLabel(lang, delta, isAligned),
                  style: TextStyle(
                    color: isAligned ? const Color(0xFF4ADE80) : Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Top reference pointer
              Icon(Icons.arrow_drop_down, size: 34, color: activeColor),

              // Compass Dial
              SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: dialRotationRad,
                      child: CustomPaint(
                        size: const Size(280, 280),
                        painter: _CompassDialPainter(
                          qiblaBearing: qiblaBearing,
                          accentColor: activeColor,
                        ),
                      ),
                    ),
                    // Center readout
                    Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.background,
                        border: Border.all(
                          color: activeColor.withValues(alpha: 0.6),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            currentHeading != null
                                ? '${currentHeading.round()}°'
                                : '${qiblaBearing.round()}°',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            currentHeading != null
                                ? QiblaCalculator.cardinalDirection(
                                    currentHeading,
                                  )
                                : 'QIBLA',
                            style: TextStyle(
                              color: activeColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // Readout cards
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: lang.qiblaAngle,
                      value:
                          '${qiblaBearing.toStringAsFixed(1)}° ${QiblaCalculator.cardinalDirection(qiblaBearing)}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: lang.distanceToKaaba,
                      value: '${distanceKm.round()} km',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              if (!_sensorAvailable || currentHeading == null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppTheme.secondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          lang.compassUnavailable,
                          style: const TextStyle(
                            color: AppTheme.secondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  lang.calibrateCompass,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.secondary,
                    fontSize: 12.5,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _statusLabel(AppLocalizations lang, double? delta, bool isAligned) {
    if (delta == null) {
      return '${lang.qiblaAngle}: ${QiblaCalculator.calculateBearing(widget.locationController.latitude, widget.locationController.longitude).toStringAsFixed(1)}°';
    }
    if (isAligned) {
      return lang.alignedWithQibla;
    }
    final deg = delta.abs().round();
    return delta > 0 ? '${lang.turnRight} $deg°' : '${lang.turnLeft} $deg°';
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard({required this.label, required this.value});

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
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  final double qiblaBearing;
  final Color accentColor;

  _CompassDialPainter({required this.qiblaBearing, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background circle
    final bgPaint = Paint()..color = AppTheme.surface;
    canvas.drawCircle(center, radius, bgPaint);

    // Outer border
    final borderPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius - 2, borderPaint);

    // Degree tick marks
    for (int deg = 0; deg < 360; deg += 5) {
      final isMajor = deg % 30 == 0;
      final isMedium = deg % 15 == 0;
      final tickLength = isMajor ? 14.0 : (isMedium ? 9.0 : 5.0);
      final angle = (deg - 90) * math.pi / 180.0;

      final p1 = Offset(
        center.dx + (radius - 6) * math.cos(angle),
        center.dy + (radius - 6) * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + (radius - 6 - tickLength) * math.cos(angle),
        center.dy + (radius - 6 - tickLength) * math.sin(angle),
      );

      final tickPaint = Paint()
        ..color = isMajor
            ? Colors.white.withValues(alpha: 0.85)
            : Colors.white.withValues(alpha: 0.3)
        ..strokeWidth = isMajor ? 2.0 : 1.0;

      canvas.drawLine(p1, p2, tickPaint);
    }

    // Cardinal labels N, E, S, W
    const cardinals = {0: 'N', 90: 'E', 180: 'S', 270: 'W'};
    for (final entry in cardinals.entries) {
      final angle = (entry.key - 90) * math.pi / 180.0;
      final labelRadius = radius - 34;
      final pos = Offset(
        center.dx + labelRadius * math.cos(angle),
        center.dy + labelRadius * math.sin(angle),
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: entry.value,
          style: TextStyle(
            color: entry.key == 0 ? AppTheme.primary : Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(pos.dx - textPainter.width / 2, pos.dy - textPainter.height / 2),
      );
    }

    // Qibla needle
    final qiblaRad = (qiblaBearing - 90) * math.pi / 180.0;
    final tipPos = Offset(
      center.dx + (radius - 26) * math.cos(qiblaRad),
      center.dy + (radius - 26) * math.sin(qiblaRad),
    );

    final qiblaLinePaint = Paint()
      ..color = const Color(0xFF22C55E)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, tipPos, qiblaLinePaint);

    // Qibla arrowhead / Kaaba dot
    final kaabaDotPaint = Paint()..color = const Color(0xFF22C55E);
    canvas.drawCircle(tipPos, 8, kaabaDotPaint);
    final kaabaInner = Paint()..color = Colors.black;
    canvas.drawRect(
      Rect.fromCenter(center: tipPos, width: 7, height: 7),
      kaabaInner,
    );
  }

  @override
  bool shouldRepaint(covariant _CompassDialPainter oldDelegate) {
    return oldDelegate.qiblaBearing != qiblaBearing ||
        oldDelegate.accentColor != accentColor;
  }
}
