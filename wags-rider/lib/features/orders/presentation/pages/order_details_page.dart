import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wags_rider/config/theme/app_theme.dart';
import 'package:wags_rider/core/constants.dart';
import 'package:wags_rider/core/widgets.dart';
import 'package:wags_rider/features/orders/data/providers/rider_order_provider.dart';
import 'package:wags_rider/features/auth/data/providers/rider_auth_provider.dart';

class OrderDetailsPage extends ConsumerStatefulWidget {
  final String orderId;
  final Map<String, dynamic> order;

  const OrderDetailsPage({
    Key? key,
    required this.orderId,
    required this.order,
  }) : super(key: key);

  @override
  ConsumerState<OrderDetailsPage> createState() => _OrderDetailsPageState();
}

class _OrderDetailsPageState extends ConsumerState<OrderDetailsPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  bool _isAccepting = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final riderId = ref.watch(riderAuthProvider).value?.uid;
    final status = widget.order['status'] ?? AppConstants.orderStatusPlaced;
    final isAssignedToMe = widget.order['riderId'] == riderId;
    final isAvailable = status == AppConstants.orderStatusPlaced;

    return Scaffold(
      backgroundColor: AppColors.background,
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
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 60,
                  bottom: isAvailable ? 120 : 100,
                ),
                child: Column(
                  children: [
                    // ── Hero: Earnings Display ──
                    _buildEarningsHero(context),
                    const SizedBox(height: AppSpacing.xl),

                    // ── Status Badge ──
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      child: _buildStatusBanner(context, status),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // ── Customer Details ──
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      child: _buildSection(
                        context,
                        title: 'Customer',
                        icon: Icons.person_outline_rounded,
                        child: Column(
                          children: [
                            _DetailRow(
                              label: 'Name',
                              value: widget.order['customerName'] ??
                                  'Anonymous',
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _DetailRow(
                              label: 'Phone',
                              value:
                                  widget.order['customerPhone'] ?? 'N/A',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.base),

                    // ── Pickup Location ──
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      child: _buildSection(
                        context,
                        title: 'Pickup Location',
                        icon: Icons.location_on_outlined,
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.lightBlue,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.sm),
                              ),
                              child: const Icon(
                                Icons.navigation_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                widget.order['pickupAddress'] ??
                                    'No address provided',
                                style:
                                    Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          color: AppColors.textPrimary,
                                        ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.base),

                    // ── Order Items ──
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      child: _buildSection(
                        context,
                        title: 'Order Items',
                        icon: Icons.receipt_long_outlined,
                        child: Column(
                          children: [
                            ..._buildServiceItems(context),
                            const Divider(height: AppSpacing.xl),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  'KES ${widget.order['totalPrice'] ?? 0}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Bottom Accept / Track Button ──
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
                    boxShadow: AppShadows.elevated,
                  ),
                  child: _buildBottomAction(context, status, isAssignedToMe),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEarningsHero(BuildContext context) {
    final totalPrice = widget.order['totalPrice'] ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.xxl,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.secondary],
          ),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.3),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              'Potential Earnings',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.white.withOpacity(0.7),
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'KES $totalPrice',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 48,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${widget.order['services']?.length ?? 0} services • ${widget.order['laundromatName'] ?? 'Laundromat'}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.white.withOpacity(0.7),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBanner(BuildContext context, String status) {
    Color bannerColor;
    String statusLabel;
    IconData statusIcon;

    switch (status) {
      case AppConstants.orderStatusPlaced:
        bannerColor = AppColors.accent;
        statusLabel = 'AVAILABLE FOR PICKUP';
        statusIcon = Icons.local_shipping_outlined;
        break;
      case AppConstants.orderStatusAssigned:
        bannerColor = AppColors.secondary;
        statusLabel = 'ASSIGNED TO YOU';
        statusIcon = Icons.assignment_ind_rounded;
        break;
      case AppConstants.orderStatusDelivered:
        bannerColor = AppColors.secondary;
        statusLabel = 'COMPLETED';
        statusIcon = Icons.check_circle_outline_rounded;
        break;
      default:
        bannerColor = AppColors.textMuted;
        statusLabel = status.toUpperCase();
        statusIcon = Icons.info_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: bannerColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: bannerColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: bannerColor, size: 22),
          const SizedBox(width: AppSpacing.md),
          Text(
            statusLabel,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: bannerColor,
                  letterSpacing: 0.5,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return WagsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.textMuted, size: 18),
              const SizedBox(width: AppSpacing.sm),
              Text(
                title,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.textMuted,
                      letterSpacing: 0.5,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.base),
          child,
        ],
      ),
    );
  }

  List<Widget> _buildServiceItems(BuildContext context) {
    final services = widget.order['services'] as List? ?? [];
    return services.map((service) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Row(
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.lightBlue,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                'x${service['quantity'] ?? 1}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                service['name'] ?? 'Service',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(
              'KES ${service['price'] ?? 0}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildBottomAction(
      BuildContext context, String status, bool isAssignedToMe) {
    if (status == AppConstants.orderStatusPlaced) {
      return SizedBox(
        height: 56,
        child: ElevatedButton(
          onPressed: _isAccepting
              ? null
              : () => _acceptOrder(context, ref),
          child: _isAccepting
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
                    const Icon(Icons.check_circle_outline_rounded, size: 22),
                    const SizedBox(width: AppSpacing.sm),
                    const Text('Accept Order'),
                  ],
                ),
        ),
      );
    }

    if (isAssignedToMe && status != AppConstants.orderStatusDelivered) {
      return SizedBox(
        height: 56,
        child: ElevatedButton(
          onPressed: () => context.push(
              '/tracking/${widget.orderId}', extra: widget.order),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.secondary,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.navigation_rounded, size: 22),
              const SizedBox(width: AppSpacing.sm),
              const Text('Go to Tracking'),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Future<void> _acceptOrder(BuildContext context, WidgetRef ref) async {
    final riderId = ref.read(riderAuthProvider).value?.uid;
    if (riderId == null) return;

    setState(() => _isAccepting = true);
    try {
      await ref.read(riderOrderProvider.notifier).acceptOrder(
            orderId: widget.orderId,
            riderId: riderId,
          );
      if (mounted) {
        CustomSnackBar.showSuccess(context, 'Order accepted!');
        context.push(
            '/tracking/${widget.orderId}', extra: widget.order);
      }
    } catch (e) {
      if (mounted) {
        CustomSnackBar.showError(context, 'Failed to accept order: $e');
      }
    } finally {
      if (mounted) setState(() => _isAccepting = false);
    }
  }
}

// ─────────────────────────────────────────────────────────────
//  Detail Row
// ─────────────────────────────────────────────────────────────
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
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
    );
  }
}
