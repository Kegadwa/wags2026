import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:wags_rider/config/theme/app_theme.dart';
import 'package:wags_rider/core/constants.dart';
import 'package:wags_rider/core/widgets.dart';
import 'package:wags_rider/services/location_providers.dart';
import 'package:wags_rider/features/orders/data/providers/rider_order_provider.dart';

class RiderTrackingPage extends ConsumerStatefulWidget {
  final String orderId;
  final Map<String, dynamic> order;

  const RiderTrackingPage({
    Key? key,
    required this.orderId,
    required this.order,
  }) : super(key: key);

  @override
  ConsumerState<RiderTrackingPage> createState() => _RiderTrackingPageState();
}

class _RiderTrackingPageState extends ConsumerState<RiderTrackingPage> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  bool _isTracking = false;
  String _currentStatus = '';
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.order['status'] ?? AppConstants.orderStatusAssigned;
    _startTracking();
  }

  Future<void> _startTracking() async {
    final trackingService = ref.read(riderTrackingServiceProvider);
    final success = await trackingService
        .requestPermissionAndStartTracking(widget.orderId);
    if (success) {
      setState(() => _isTracking = true);
    }
  }

  @override
  void dispose() {
    ref.read(riderTrackingServiceProvider).stopTracking();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _mapController?.setMapStyle(silverMapStyle);
    _updateMarkers();
  }

  void _updateMarkers() {
    setState(() {
      _markers.add(
        Marker(
          markerId: const MarkerId('pickup'),
          position: const LatLng(-1.286389, 36.817223),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: 'Pickup Location'),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final locationAsync = ref.watch(riderLocationProvider);

    // Update map marker when location changes
    locationAsync.whenData((position) {
      if (position != null) {
        _markers.removeWhere((m) => m.markerId.value == 'rider');
        _markers.add(
          Marker(
            markerId: const MarkerId('rider'),
            position: LatLng(position.latitude, position.longitude),
            rotation: position.bearing,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
            infoWindow: const InfoWindow(title: 'Your Location'),
          ),
        );
        
        // Auto-center map if tracking is active
        if (_isTracking && _mapController != null) {
          _mapController?.animateCamera(
            CameraUpdate.newLatLng(LatLng(position.latitude, position.longitude)),
          );
        }
      }
    });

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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.full),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _isTracking
                          ? AppColors.secondary
                          : AppColors.textMuted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isTracking ? 'Live' : 'Offline',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: _isTracking
                              ? AppColors.secondary
                              : AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── Full-screen Map ──
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: const CameraPosition(
              target: LatLng(-1.286389, 36.817223),
              zoom: 14,
            ),
            markers: _markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
          ),

          // ── Re-center FAB ──
          Positioned(
            right: AppSpacing.lg,
            bottom: 320,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                boxShadow: AppShadows.card,
              ),
              child: IconButton(
                icon: const Icon(Icons.my_location_rounded,
                    color: AppColors.secondary),
                onPressed: () {
                  _mapController?.animateCamera(
                    CameraUpdate.newLatLng(
                        const LatLng(-1.286389, 36.817223)),
                  );
                },
              ),
            ),
          ),

          // ── GPS init overlay ──
          if (!_isTracking)
            Container(
              color: AppColors.textPrimary.withOpacity(0.3),
              child: Center(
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
                        'Initializing GPS Tracking...',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── Bottom Tracking Sheet ──
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildTrackingSheet(context),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingSheet(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: AppSpacing.lg,
        left: AppSpacing.xl,
        right: AppSpacing.xl,
        bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: AppShadows.elevated,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Status + Icon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Status',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getStatusDisplayName(_currentStatus),
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                    ),
                  ],
                ),
              ),
              _buildStatusOrb(),
            ],
          ),

          // Progress bar
          const SizedBox(height: AppSpacing.base),
          _buildProgressBar(),

          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.lg),

          // Order info row
          Row(
            children: [
              _MiniInfo(
                icon: Icons.receipt_long_outlined,
                label: '#${widget.orderId.substring(0, 8)}',
              ),
              const SizedBox(width: AppSpacing.xl),
              _MiniInfo(
                icon: Icons.payments_outlined,
                label: 'KES ${widget.order['totalPrice'] ?? 0}',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Action button
          _buildActionButton(),
        ],
      ),
    );
  }

  Widget _buildStatusOrb() {
    final statusData = _getStatusData();
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: statusData.color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(statusData.icon, color: statusData.color, size: 26),
    );
  }

  Widget _buildProgressBar() {
    const statusOrder = [
      AppConstants.orderStatusAssigned,
      AppConstants.orderStatusPickedUp,
      AppConstants.orderStatusWashing,
      AppConstants.orderStatusOutForDelivery,
      AppConstants.orderStatusDelivered,
    ];
    final currentIndex = statusOrder.indexOf(_currentStatus);
    final progress =
        currentIndex >= 0 ? (currentIndex + 1) / statusOrder.length : 0.0;

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: AppColors.grey100,
            valueColor:
                const AlwaysStoppedAnimation<Color>(AppColors.secondary),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Step ${currentIndex + 1} of ${statusOrder.length}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            Text(
              '${(progress * 100).toInt()}%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton() {
    String label = '';
    String nextStatus = '';
    IconData icon = Icons.arrow_forward_rounded;

    if (_currentStatus == AppConstants.orderStatusAssigned) {
      label = 'Mark as Picked Up';
      nextStatus = AppConstants.orderStatusPickedUp;
      icon = Icons.inventory_2_outlined;
    } else if (_currentStatus == AppConstants.orderStatusPickedUp) {
      label = 'Mark as Washing';
      nextStatus = AppConstants.orderStatusWashing;
      icon = Icons.local_laundry_service_outlined;
    } else if (_currentStatus == AppConstants.orderStatusWashing) {
      label = 'Out for Delivery';
      nextStatus = AppConstants.orderStatusOutForDelivery;
      icon = Icons.delivery_dining_rounded;
    } else if (_currentStatus == AppConstants.orderStatusOutForDelivery) {
      label = 'Complete Delivery';
      nextStatus = AppConstants.orderStatusDelivered;
      icon = Icons.check_circle_outline_rounded;
    }

    if (label.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 56,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isUpdating ? null : () => _updateStatus(nextStatus),
        child: _isUpdating
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22),
                  const SizedBox(width: AppSpacing.sm),
                  Text(label),
                ],
              ),
      ),
    );
  }

  _StatusData _getStatusData() {
    switch (_currentStatus) {
      case AppConstants.orderStatusAssigned:
        return _StatusData(Icons.assignment_ind_rounded, AppColors.accent);
      case AppConstants.orderStatusPickedUp:
        return _StatusData(Icons.local_shipping_rounded, AppColors.secondary);
      case AppConstants.orderStatusWashing:
        return _StatusData(
            Icons.local_laundry_service_rounded, AppColors.primary);
      case AppConstants.orderStatusOutForDelivery:
        return _StatusData(Icons.delivery_dining_rounded, AppColors.secondary);
      case AppConstants.orderStatusDelivered:
        return _StatusData(
            Icons.check_circle_rounded, AppColors.secondary);
      default:
        return _StatusData(Icons.info_rounded, AppColors.textMuted);
    }
  }

  String _getStatusDisplayName(String status) {
    switch (status) {
      case AppConstants.orderStatusAssigned:
        return 'Assigned';
      case AppConstants.orderStatusPickedUp:
        return 'Picked Up';
      case AppConstants.orderStatusWashing:
        return 'In Laundry';
      case AppConstants.orderStatusOutForDelivery:
        return 'Out for Delivery';
      case AppConstants.orderStatusDelivered:
        return 'Delivered';
      default:
        return status;
    }
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _isUpdating = true);
    try {
      await ref.read(riderOrderProvider.notifier).updateOrderStatus(
            orderId: widget.orderId,
            status: status,
          );
      setState(() {
        _currentStatus = status;
        _isUpdating = false;
      });

      if (status == AppConstants.orderStatusDelivered) {
        await ref.read(riderTrackingServiceProvider).stopTracking();
        if (mounted) {
          CustomSnackBar.showSuccess(context, 'Delivery Completed! 🎉');
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      setState(() => _isUpdating = false);
      if (mounted) {
        CustomSnackBar.showError(context, 'Error updating status: $e');
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────
//  Status Data
// ─────────────────────────────────────────────────────────────
class _StatusData {
  final IconData icon;
  final Color color;
  const _StatusData(this.icon, this.color);
}

// ─────────────────────────────────────────────────────────────
//  Mini Info
// ─────────────────────────────────────────────────────────────
class _MiniInfo extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniInfo({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textMuted, size: 18),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
