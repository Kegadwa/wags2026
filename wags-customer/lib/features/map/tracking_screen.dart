import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:async';
import 'package:logger/logger.dart';
import 'package:wags_customer/config/theme/app_theme.dart';
import 'package:wags_customer/core/widgets.dart';
import 'package:wags_customer/services/map_provider.dart';

/// High-performance real-time tracking screen with smooth marker animation
class TrackingScreen extends ConsumerStatefulWidget {
  final String orderId;
  final String riderName;
  final String? destinationAddress;
  final LatLng? destinationLatLng;

  const TrackingScreen({
    super.key,
    required this.orderId,
    required this.riderName,
    this.destinationAddress,
    this.destinationLatLng,
  });

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen>
    with TickerProviderStateMixin {
  late GoogleMapController _mapController;
  late AnimationController _markerAnimationController;
  late Animation<double> _markerAnimation;

  LatLng? _animatedPosition;
  LatLng? _targetPosition;
  double _currentBearing = 0.0;
  final Logger _logger = Logger();

  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  BitmapDescriptor? _riderMarkerIcon;

  final bool _showError = false;
  final String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _markerAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _loadCustomMarkerIcon();
  }

  @override
  void dispose() {
    _markerAnimationController.dispose();
    super.dispose();
  }

  /// Load custom delivery van marker icon
  Future<void> _loadCustomMarkerIcon() async {
    try {
      _riderMarkerIcon = await BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(48, 48)),
        'assets/images/delivery_van.png',
      );
    } catch (e) {
      _logger.w('Failed to load custom marker, using default: $e');
      _riderMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(
        BitmapDescriptor.hueAzure,
      );
    }

    if (mounted) {
      setState(() {});
    }
  }

  /// Smooth marker interpolation between positions
  void _animateMarkerToPosition(LatLng newPosition, double bearing) {
    if (_animatedPosition == null) {
      _animatedPosition = newPosition;
      setState(() {});
      return;
    }

    _targetPosition = newPosition;
    _currentBearing = bearing;

    _markerAnimationController.reset();
    _markerAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _markerAnimationController, curve: Curves.linear),
    )..addListener(() {
        if (mounted && _animatedPosition != null && _targetPosition != null) {
          setState(() {
            _animatedPosition = _interpolateLatLng(
              _markerAnimation.value,
              _animatedPosition!,
              _targetPosition!,
            );
          });
        }
      });

    _markerAnimationController.forward();
  }

  /// Linear interpolation between two LatLng points
  LatLng _interpolateLatLng(double fraction, LatLng start, LatLng end) {
    final lat = start.latitude + (end.latitude - start.latitude) * fraction;
    final lng = start.longitude + (end.longitude - start.longitude) * fraction;
    return LatLng(lat, lng);
  }

  /// Update markers on map
  void _updateMarkers(LatLng riderPosition) {
    _markers.clear();

    // Rider marker with bearing-based rotation
    if (_riderMarkerIcon != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('rider'),
          position: riderPosition,
          icon: _riderMarkerIcon!,
          infoWindow: InfoWindow(
            title: widget.riderName,
            snippet: 'Bearing: ${_currentBearing.toStringAsFixed(1)}°',
          ),
          rotation: _currentBearing,
        ),
      );
    }

    // Destination marker
    if (widget.destinationLatLng != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: widget.destinationLatLng!,
          infoWindow: InfoWindow(
            title: 'Destination',
            snippet: widget.destinationAddress,
          ),
        ),
      );
    }

    if (mounted) {
      setState(() {});
    }
  }

  /// Draw route polyline
  void _drawRoute(LatLng riderPosition, LatLng destinationPosition) {
    _polylines.clear();

    _polylines.add(
      Polyline(
        polylineId: const PolylineId('active_route'),
        points: [riderPosition, destinationPosition],
        color: AppColors.secondary,
        width: 5,
        geodesic: true,
        patterns: [
          PatternItem.dash(30),
          PatternItem.gap(20),
        ],
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  /// Load Silver Tech map style
  void _loadMapStyle() {
    _mapController.setMapStyle(silverMapStyle);
  }

  /// Animate camera to show rider and destination
  void _animateCamera(LatLng riderPosition) {
    if (widget.destinationLatLng != null) {
      final bounds = _getLatLngBounds(riderPosition, widget.destinationLatLng!);
      _mapController.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 100),
      );
    } else {
      _mapController.animateCamera(
        CameraUpdate.newLatLngZoom(riderPosition, 18),
      );
    }
  }

  /// Calculate bounds from two points
  LatLngBounds _getLatLngBounds(LatLng point1, LatLng point2) {
    return LatLngBounds(
      southwest: LatLng(
        point1.latitude < point2.latitude ? point1.latitude : point2.latitude,
        point1.longitude < point2.longitude
            ? point1.longitude
            : point2.longitude,
      ),
      northeast: LatLng(
        point1.latitude > point2.latitude ? point1.latitude : point2.latitude,
        point1.longitude > point2.longitude
            ? point1.longitude
            : point2.longitude,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trackingState = ref.watch(mapStateProvider(widget.orderId));

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
              boxShadow: AppShadows.card,
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.full),
            boxShadow: AppShadows.card,
          ),
          child: Text(
            'Tracking ${widget.riderName}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        centerTitle: true,
      ),
      body: trackingState.when(
        data: (markerState) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _animateMarkerToPosition(
                markerState.currentPosition, markerState.bearing);
            _updateMarkers(markerState.currentPosition);

            if (widget.destinationLatLng != null) {
              _drawRoute(
                  markerState.currentPosition, widget.destinationLatLng!);
            }
          });

          return Stack(
            children: [
              GoogleMap(
                onMapCreated: (controller) {
                  _mapController = controller;
                  _loadMapStyle();
                },
                initialCameraPosition: CameraPosition(
                  target: markerState.currentPosition,
                  zoom: 18,
                ),
                markers: _markers,
                polylines: _polylines,
                myLocationButtonEnabled: false,
                myLocationEnabled: false,
                mapType: MapType.normal,
                compassEnabled: false,
                zoomControlsEnabled: false,
              ),

              // ── Speed/Bearing Info Pill ──
              Positioned(
                top: MediaQuery.of(context).padding.top + 60,
                right: AppSpacing.lg,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.base,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(markerState.speed * 3.6).toStringAsFixed(1)}',
                        style:
                            Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                      ),
                      Text(
                        'km/h',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),

              // ── Re-center FAB ──
              Positioned(
                right: AppSpacing.lg,
                bottom: 140,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    shape: BoxShape.circle,
                    boxShadow: AppShadows.card,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.my_location_rounded,
                        color: AppColors.secondary),
                    onPressed: () =>
                        _animateCamera(markerState.currentPosition),
                  ),
                ),
              ),

              // ── Bottom Status Bar ──
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.only(
                    left: AppSpacing.xl,
                    right: AppSpacing.xl,
                    top: AppSpacing.lg,
                    bottom: MediaQuery.of(context).padding.bottom +
                        AppSpacing.lg,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28)),
                    boxShadow: AppShadows.elevated,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Drag handle
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.base),

                      // Status row
                      Row(
                        children: [
                          // Status indicator dot
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: markerState.isMoving
                                  ? AppColors.secondary.withOpacity(0.1)
                                  : AppColors.textMuted.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: markerState.isMoving
                                      ? AppColors.secondary
                                      : AppColors.textMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  markerState.isMoving
                                      ? 'Rider is en route'
                                      : 'Rider stationary',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                Text(
                                  'Updated ${_formatTime(markerState.lastUpdate)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall,
                                ),
                              ],
                            ),
                          ),
                          // Bearing indicator
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.lightBlue,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.navigation_rounded,
                                  color: AppColors.primary,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${_currentBearing.toStringAsFixed(0)}°',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => Stack(
          children: [
            Container(color: AppColors.grey100),
            Center(
              child: WagsCard(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text(
                      'Connecting to rider...',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        error: (error, stack) => Center(
          child: EmptyState(
            icon: Icons.location_off_rounded,
            title: 'Tracking Unavailable',
            subtitle: error.toString(),
            actionLabel: 'Retry',
            onActionPressed: () {
              ref.refresh(mapStateProvider(widget.orderId));
            },
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}
