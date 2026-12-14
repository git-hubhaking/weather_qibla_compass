import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/location_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../shared/widgets/feature_card.dart';

class LocationScreen extends StatelessWidget {
  final LocationController locationController;

  const LocationScreen({super.key, required this.locationController});

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context)!;

    return AnimatedBuilder(
      animation: locationController,
      builder: (context, _) {
        final hasFix = locationController.hasGpsFix;
        final issue = locationController.issue;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FeatureCard(
                icon: hasFix ? Icons.gps_fixed : Icons.my_location,
                title: lang.currentLocation,
                description: hasFix
                    ? locationController.placeName
                    : lang.usingDefaultLocation,
              ),

              if (issue != LocationIssue.none) ...[
                const SizedBox(height: 16),
                _IssueBanner(
                  issue: issue,
                  lang: lang,
                  errorDetail: locationController.errorDetail,
                  onOpenSettings: locationController.openAppOrLocationSettings,
                  onRetry: locationController.refreshLocation,
                ),
              ],

              const SizedBox(height: 16),

              // Coordinates & Metrics Grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _MetricCard(
                    icon: Icons.north,
                    label: lang.latitude,
                    value: '${locationController.latitude.toStringAsFixed(5)}°',
                  ),
                  _MetricCard(
                    icon: Icons.east,
                    label: lang.longitude,
                    value:
                        '${locationController.longitude.toStringAsFixed(5)}°',
                  ),
                  _MetricCard(
                    icon: Icons.radar,
                    label: lang.accuracy,
                    value: locationController.accuracyMeters != null
                        ? '±${locationController.accuracyMeters!.toStringAsFixed(1)} m'
                        : '--',
                  ),
                  _MetricCard(
                    icon: Icons.terrain,
                    label: lang.altitude,
                    value: locationController.altitudeMeters != null
                        ? '${locationController.altitudeMeters!.toStringAsFixed(1)} m'
                        : '--',
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Live GPS Tracking Toggle
              Material(
                color: AppTheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppTheme.primary,
                    title: Text(
                      lang.liveTracking,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      locationController.isLiveTracking
                          ? lang.gpsActive
                          : (locationController.lastUpdated != null
                                ? '${lang.lastUpdated}: ${DateFormat.Hm().format(locationController.lastUpdated!)}'
                                : lang.usingDefaultLocation),
                      style: const TextStyle(
                        color: AppTheme.secondary,
                        fontSize: 12,
                      ),
                    ),
                    value: locationController.isLiveTracking,
                    onChanged: (_) => locationController.toggleLiveTracking(),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: locationController.isLoading
                    ? null
                    : locationController.refreshLocation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: locationController.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh),
                label: Text(
                  locationController.isLoading
                      ? lang.loading
                      : lang.refreshLocation,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppTheme.primary),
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
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _IssueBanner extends StatelessWidget {
  final LocationIssue issue;
  final AppLocalizations lang;
  final String? errorDetail;
  final VoidCallback onOpenSettings;
  final VoidCallback onRetry;

  const _IssueBanner({
    required this.issue,
    required this.lang,
    required this.errorDetail,
    required this.onOpenSettings,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final message = switch (issue) {
      LocationIssue.serviceDisabled => lang.locationServiceDisabled,
      LocationIssue.permissionDenied ||
      LocationIssue.permissionDeniedForever => lang.permissionRequired,
      LocationIssue.unknownError => errorDetail ?? lang.tryAgain,
      LocationIssue.none => '',
    };

    final showSettings =
        issue == LocationIssue.permissionDeniedForever ||
        issue == LocationIssue.serviceDisabled;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: showSettings ? onOpenSettings : onRetry,
            child: Text(showSettings ? lang.openSettings : lang.tryAgain),
          ),
        ],
      ),
    );
  }
}
