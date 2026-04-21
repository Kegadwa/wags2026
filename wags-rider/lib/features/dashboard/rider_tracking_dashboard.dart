import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:wags_rider/config/theme/app_theme.dart';
import 'package:wags_rider/core/widgets.dart';
import 'package:wags_rider/services/rider_tracking_service.dart';
import 'package:wags_rider/services/location_providers.dart';

/// Example screen showing how to use the RiderTrackingService
/// This demonstrates the rider app tracking workflow
class RiderTrackingDashboard extends ConsumerStatefulWidget {
  final String orderId;

  const RiderTrackingDashboard({
    Key? key,
    required this.orderId,
  }) : super(key: key);

  @override
  ConsumerState<RiderTrackingDashboard> createState() =>
      _RiderTrackingDashboardState();
}

class _RiderTrackingDashboardState
    extends ConsumerState<RiderTrackingDashboard> {
  late RiderTrackingService _trackingService;
  final Logger _logger = Logger();
  String? _statusMessage;
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();
    // Get the tracking service from Riverpod
    _trackingService = ref.read(riderTrackingServiceProvider);
  }

  /// Start tracking with permission request
  Future<void> _startTracking() async {
    setState(() {
      _isInitializing = true;
      _statusMessage = 'Requesting permissions...';
    });

    try {
      final success = await _trackingService.requestPermissionAndStartTracking(
        widget.orderId,
      );

      setState(() {
        _statusMessage = success
            ? 'Tracking started! Sending location to server...'
            : 'Failed to start tracking. Please check permissions.';
        _isInitializing = false;
      });

      if (!success) {
        _logger.w('Failed to start tracking');
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: ${e.toString()}';
        _isInitializing = false;
      });
      _logger.e('Error starting tracking: $e');
    }
  }

  /// Stop tracking
  Future<void> _stopTracking() async {
    await _trackingService.stopTracking();
    setState(() {
      _statusMessage = 'Tracking stopped';
    });
  }

  /// Pause tracking
  void _pauseTracking() {
    _trackingService.pauseTracking();
    setState(() {
      _statusMessage = 'Tracking paused';
    });
  }

  /// Resume tracking
  void _resumeTracking() {
    _trackingService.resumeTracking();
    setState(() {
      _statusMessage = 'Tracking resumed';
    });
  }

  @override
  void dispose() {
    // Clean up resources when leaving the screen
    _trackingService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rider Tracking'),
        backgroundColor: AppColors.background,
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Status message
            if (_statusMessage != null)
              WagsCard(
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        _statusMessage!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.xxl),

            // Current Status Display
            WagsCard(
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _trackingService.isTracking
                          ? AppColors.secondary.withOpacity(0.1)
                          : AppColors.grey100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _trackingService.isTracking
                          ? Icons.wifi_tethering_rounded
                          : Icons.wifi_tethering_off_rounded,
                      color: _trackingService.isTracking
                          ? AppColors.secondary
                          : AppColors.textMuted,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _trackingService.isTracking
                        ? 'Tracking Active'
                        : 'Tracking Inactive',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: _trackingService.isTracking
                              ? AppColors.secondary
                              : AppColors.textMuted,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_trackingService.currentOrderId != null)
                    Text(
                      'Order: ${_trackingService.currentOrderId}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),

            // Location Updates Stream Display
            if (_trackingService.isTracking)
              Expanded(
                child: Consumer(
                  builder: (context, ref, child) {
                    final locationUpdates =
                        ref.watch(throttledLocationUpdatesProvider);

                    return locationUpdates.when(
                      data: (position) => WagsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined,
                                    color: AppColors.textMuted, size: 18),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  'Current Location',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(color: AppColors.textMuted),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.base),
                            _LocationRow(
                              label: 'Latitude',
                              value: position.latitude.toStringAsFixed(6),
                            ),
                            _LocationRow(
                              label: 'Longitude',
                              value: position.longitude.toStringAsFixed(6),
                            ),
                            _LocationRow(
                              label: 'Bearing',
                              value: '${position.bearing.toStringAsFixed(1)}°',
                            ),
                            _LocationRow(
                              label: 'Speed',
                              value:
                                  '${(position.speed * 3.6).toStringAsFixed(1)} km/h',
                            ),
                            _LocationRow(
                              label: 'Accuracy',
                              value: '${position.accuracy.toStringAsFixed(2)}m',
                            ),
                          ],
                        ),
                      ),
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.secondary,
                          strokeWidth: 3,
                        ),
                      ),
                      error: (error, stack) => EmptyState(
                        icon: Icons.error_outline_rounded,
                        title: 'Location Error',
                        subtitle: error.toString(),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: AppSpacing.xl),

            // Action Buttons
            if (!_trackingService.isTracking)
              SizedBox(
                height: 56,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isInitializing ? null : _startTracking,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start Tracking'),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pauseTracking,
                      icon: const Icon(Icons.pause_rounded),
                      label: const Text('Pause'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 56),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _stopTracking,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('Stop'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.darkBorder,
                        minimumSize: const Size(0, 56),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Location Data Row
// ─────────────────────────────────────────────────────────────
class _LocationRow extends StatelessWidget {
  final String label;
  final String value;

  const _LocationRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
