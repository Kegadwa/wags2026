import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wags_rider/config/theme/app_theme.dart';
import 'package:wags_rider/core/constants.dart';
import 'package:wags_rider/core/widgets.dart';
import 'package:wags_rider/features/auth/data/providers/rider_auth_provider.dart';
import 'package:wags_rider/features/orders/data/providers/rider_order_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RiderDashboardPage extends ConsumerStatefulWidget {
  const RiderDashboardPage({Key? key}) : super(key: key);

  @override
  ConsumerState<RiderDashboardPage> createState() =>
      _RiderDashboardPageState();
}

class _RiderDashboardPageState extends ConsumerState<RiderDashboardPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isOnline = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Header ──
            _buildHeader(context),

            // ── Go Online Toggle ──
            _buildOnlineToggle(context),

            // ── Quick Stats ──
            _buildQuickStats(context),

            // ── Tab Bar ──
            Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.grey100,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  boxShadow: AppShadows.card,
                ),
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                tabs: const [
                  Tab(text: 'Available'),
                  Tab(text: 'Active'),
                  Tab(text: 'History'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.base),

            // ── Tab Content ──
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  _AvailableOrdersTab(),
                  _ActiveOrdersTab(),
                  _OrderHistoryTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.base,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.two_wheeler_rounded,
              color: AppColors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.dashboard,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(
                  _isOnline ? 'You\'re online' : 'You\'re offline',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _isOnline
                            ? AppColors.secondary
                            : AppColors.textMuted,
                      ),
                ),
              ],
            ),
          ),
          // Earnings button
          _HeaderIconButton(
            icon: Icons.account_balance_wallet_outlined,
            onTap: () => context.push('/earnings'),
          ),
          const SizedBox(width: AppSpacing.sm),
          // Logout
          _HeaderIconButton(
            icon: Icons.logout_rounded,
            onTap: () {
              ref.read(riderAuthProvider.notifier).signOut();
              context.go('/login');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineToggle(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: GestureDetector(
        onTap: () async {
          final newState = !_isOnline;
          setState(() => _isOnline = newState);
          try {
            final riderId = ref.read(riderAuthProvider).value?.uid;
            if (riderId != null) {
              await FirebaseFirestore.instance
                  .collection('riders')
                  .doc(riderId)
                  .set({'isOnline': newState}, SetOptions(merge: true));
            }
          } catch (e) {
            setState(() => _isOnline = !newState);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Failed to update status')),
              );
            }
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          decoration: BoxDecoration(
            gradient: _isOnline
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.secondary],
                  )
                : null,
            color: _isOnline ? null : AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: _isOnline
                ? null
                : Border.all(color: AppColors.border, width: 1.5),
            boxShadow: _isOnline
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.25),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : AppShadows.card,
          ),
          child: Row(
            children: [
              // Pulsing indicator
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _isOnline
                      ? AppColors.white.withOpacity(0.2)
                      : AppColors.grey100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isOnline
                      ? Icons.wifi_tethering_rounded
                      : Icons.wifi_tethering_off_rounded,
                  color: _isOnline ? AppColors.white : AppColors.textMuted,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.base),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isOnline ? 'Online' : 'Offline',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: _isOnline
                                ? AppColors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      _isOnline
                          ? 'Receiving delivery requests'
                          : 'Tap to start receiving orders',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: _isOnline
                                ? AppColors.white.withOpacity(0.8)
                                : AppColors.textMuted,
                          ),
                    ),
                  ],
                ),
              ),
              // Toggle
              Switch(
                value: _isOnline,
                onChanged: (value) {
                  setState(() => _isOnline = value);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.base,
      ),
      child: Row(
        children: [
          Expanded(
            child: _QuickStatCard(
              label: 'Today\'s Earnings',
              value: 'KES 3,500',
              icon: Icons.trending_up_rounded,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _QuickStatCard(
              label: 'Completed',
              value: '12',
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Header Icon Button
// ─────────────────────────────────────────────────────────────
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.grey100,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Icon(icon, color: AppColors.textSecondary, size: 20),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Quick Stat Card
// ─────────────────────────────────────────────────────────────
class _QuickStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _QuickStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return WagsCard(
      padding: const EdgeInsets.all(AppSpacing.base),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Available Orders Tab
// ─────────────────────────────────────────────────────────────
class _AvailableOrdersTab extends ConsumerWidget {
  const _AvailableOrdersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const laundromatId = 'test-laundromat-id';
    final ordersAsync = ref.watch(availableOrdersProvider(laundromatId));

    return ordersAsync.when(
      data: (orders) {
        if (orders.isEmpty) {
          return EmptyState(
            icon: Icons.inbox_outlined,
            title: AppStrings.noOrders,
            subtitle: 'New orders will appear here when available',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          itemCount: orders.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final order = orders[index] as Map<String, dynamic>;
            final orderId = order['id'] ?? 'unknown_$index';
            return _PremiumOrderCard(order: order, orderId: orderId);
          },
        );
      },
      loading: () => ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, __) => const SkeletonCard(),
      ),
      error: (error, stackTrace) => EmptyState(
        icon: Icons.error_outline,
        title: 'Error loading orders',
        subtitle: '$error',
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Premium Order Card (Available)
// ─────────────────────────────────────────────────────────────
class _PremiumOrderCard extends ConsumerWidget {
  final Map<String, dynamic> order;
  final String orderId;

  const _PremiumOrderCard({required this.order, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return WagsCard(
      onTap: () => context.push('/order-details/$orderId', extra: order),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${orderId.toString().substring(0, 8)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              StatusChip(
                label: 'AVAILABLE',
                color: AppColors.accent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),

          // Services & Price
          Row(
            children: [
              Icon(Icons.local_laundry_service_outlined,
                  size: 18, color: AppColors.textMuted),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${order['services']?.length ?? 0} services',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const Spacer(),
              Text(
                'KES ${order['totalPrice']?.toString() ?? '0'}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Pickup address
          Row(
            children: [
              Icon(Icons.location_on_outlined,
                  size: 18, color: AppColors.textMuted),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  order['pickupAddress'] ?? 'No address provided',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.base),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      context.push('/order-details/$orderId', extra: order),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('Details'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () async {
                    final riderId =
                        ref.read(riderAuthProvider).value?.uid;
                    if (riderId != null) {
                      try {
                        await ref
                            .read(riderOrderProvider.notifier)
                            .acceptOrder(
                              orderId: orderId,
                              riderId: riderId,
                            );
                        if (context.mounted) {
                          context.push(
                              '/tracking/$orderId', extra: order);
                        }
                      } catch (e) {
                        if (context.mounted) {
                          CustomSnackBar.showError(
                              context, 'Error: $e');
                        }
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('Accept'),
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
//  Active Orders Tab
// ─────────────────────────────────────────────────────────────
class _ActiveOrdersTab extends ConsumerWidget {
  const _ActiveOrdersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EmptyState(
      icon: Icons.assignment_outlined,
      title: 'No active orders',
      subtitle: 'Accept an order to get started',
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Order History Tab
// ─────────────────────────────────────────────────────────────
class _OrderHistoryTab extends ConsumerWidget {
  const _OrderHistoryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EmptyState(
      icon: Icons.history_rounded,
      title: 'No order history',
      subtitle: 'Completed orders will appear here',
    );
  }
}
