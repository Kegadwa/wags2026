import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:wags_customer/config/theme/app_theme.dart';
import 'package:wags_customer/core/widgets.dart';
import 'package:wags_customer/services/providers.dart';
import 'package:wags_customer/services/map_provider.dart';

class OrderTrackingPage extends ConsumerStatefulWidget {
  final String orderId;

  const OrderTrackingPage({super.key, required this.orderId});

  @override
  ConsumerState<OrderTrackingPage> createState() => _OrderTrackingPageState();
}

class _OrderTrackingPageState extends ConsumerState<OrderTrackingPage> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _mapController?.setMapStyle(silverMapStyle);
  }

  @override
  Widget build(BuildContext context) {
    final firebaseService = ref.watch(firebaseServiceProvider);
    final orderStream = firebaseService.getOrderUpdates(widget.orderId);
    final mapState = ref.watch(mapStateProvider(widget.orderId));

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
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
            'Track Order',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder(
        stream: orderStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState();
          }

          if (!snapshot.hasData ||
              snapshot.data == null ||
              snapshot.data!.data() == null) {
            return EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Order not found',
              subtitle: 'This order may have been deleted',
            );
          }

          final orderData = snapshot.data!.data() as Map<String, dynamic>;
          final status = orderData['status'] ?? 'placed';

          // Update markers with rider position if available
          mapState.whenData((state) {
            _markers.removeWhere((m) => m.markerId.value == 'rider');
            _markers.add(
              Marker(
                markerId: const MarkerId('rider'),
                position: state.currentPosition,
                rotation: state.bearing,
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure),
                infoWindow: const InfoWindow(title: 'Rider Location'),
              ),
            );

            _mapController?.animateCamera(
              CameraUpdate.newLatLng(state.currentPosition),
            );
          });

          return Stack(
            children: [
              // ── Map ──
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
              ),

              // ── Bottom Tracking Sheet ──
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _TrackingBottomSheet(
                  orderId: widget.orderId,
                  status: status,
                  totalPrice: orderData['totalPrice']?.toString() ?? '0',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Stack(
      children: [
        Container(color: AppColors.grey100),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: AppShadows.elevated,
            ),
            child: const Column(
              children: [
                SkeletonShimmer(height: 14, width: 120),
                SizedBox(height: AppSpacing.base),
                SkeletonShimmer(height: 10, width: 200),
                SizedBox(height: AppSpacing.xl),
                SkeletonShimmer(height: 48),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Tracking Bottom Sheet
// ─────────────────────────────────────────────────────────────
class _TrackingBottomSheet extends StatelessWidget {
  final String orderId;
  final String status;
  final String totalPrice;

  const _TrackingBottomSheet({
    required this.orderId,
    required this.status,
    required this.totalPrice,
  });

  @override
  Widget build(BuildContext context) {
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
          const SizedBox(height: AppSpacing.lg),

          // Order ID & Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${orderId.substring(0, 8)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              StatusChip(
                label: status.toUpperCase(),
                color: AppColors.secondary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Timeline
          _PremiumTimeline(status: status),

          const Divider(height: AppSpacing.xxl),

          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                'KES $totalPrice',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Premium Timeline
// ─────────────────────────────────────────────────────────────
class _PremiumTimeline extends StatelessWidget {
  final String status;

  const _PremiumTimeline({required this.status});

  bool _isStatusCompleted(String checkStatus) {
    const statusOrder = [
      'placed',
      'assigned',
      'picked_up',
      'washing',
      'out_for_delivery',
      'delivered',
    ];
    int currentIdx = statusOrder.indexOf(status);
    int checkIdx = statusOrder.indexOf(checkStatus);
    return currentIdx >= checkIdx;
  }

  @override
  Widget build(BuildContext context) {
    final statuses = [
      {'key': 'placed', 'label': 'Order Placed', 'icon': Icons.receipt_long_outlined},
      {'key': 'assigned', 'label': 'Rider Assigned', 'icon': Icons.person_pin_rounded},
      {'key': 'picked_up', 'label': 'Picked Up', 'icon': Icons.inventory_2_outlined},
      {'key': 'washing', 'label': 'In Laundry', 'icon': Icons.local_laundry_service_outlined},
      {'key': 'out_for_delivery', 'label': 'Out for Delivery', 'icon': Icons.delivery_dining_rounded},
      {'key': 'delivered', 'label': 'Delivered', 'icon': Icons.check_circle_outline_rounded},
    ];

    return Column(
      children: statuses.asMap().entries.map((entry) {
        final index = entry.key;
        final s = entry.value;
        final isCompleted = _isStatusCompleted(s['key'] as String);
        final isCurrent = status == s['key'];
        final isLast = index == statuses.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Indicator column
            SizedBox(
              width: 32,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppColors.secondary
                          : AppColors.grey100,
                      shape: BoxShape.circle,
                      border: isCurrent
                          ? Border.all(
                              color: AppColors.accent, width: 2)
                          : null,
                    ),
                    child: Icon(
                      s['icon'] as IconData,
                      color: isCompleted
                          ? AppColors.white
                          : AppColors.textMuted,
                      size: 14,
                    ),
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 24,
                      color: isCompleted
                          ? AppColors.secondary
                          : AppColors.border,
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
                child: Text(
                  s['label'] as String,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            isCurrent ? FontWeight.w600 : FontWeight.w400,
                        color: isCompleted
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}
