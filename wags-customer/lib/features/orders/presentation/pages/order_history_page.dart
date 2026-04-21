import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wags_customer/config/theme/app_theme.dart';
import 'package:wags_customer/core/constants.dart';
import 'package:wags_customer/core/widgets.dart';
import 'package:wags_customer/features/orders/data/providers/order_provider.dart';

class OrderHistoryPage extends ConsumerWidget {
  const OrderHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(customerOrdersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.orderHistory),
        backgroundColor: AppColors.background,
      ),
      body: ordersAsync.when(
        data: (orders) {
          if (orders.isEmpty) {
            return EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'No orders yet',
              subtitle: 'Your order history will appear here',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: orders.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final order = orders[index];
              return _PremiumOrderCard(order: order);
            },
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: 4,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (_, __) => const SkeletonCard(),
        ),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.error_outline,
          title: 'Something went wrong',
          subtitle: 'Could not load your orders',
          actionLabel: 'Retry',
          onActionPressed: () => ref.refresh(customerOrdersProvider),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Premium Order Card
// ─────────────────────────────────────────────────────────────
class _PremiumOrderCard extends StatelessWidget {
  final dynamic order;

  const _PremiumOrderCard({required this.order});

  Color _getStatusColor(String status) {
    switch (status) {
      case 'placed':
        return AppColors.accent;
      case 'assigned':
        return AppColors.secondary;
      case 'picked_up':
        return AppColors.primary;
      case 'washing':
        return AppColors.primary;
      case 'out_for_delivery':
        return AppColors.secondary;
      case 'delivered':
        return AppColors.secondary;
      default:
        return AppColors.textMuted;
    }
  }

  String _getStatusLabel(String status) {
    return status.split('_').join(' ').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return WagsCard(
      onTap: () => GoRouter.of(context).go('/order/${order.id}/tracking'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${order.id.substring(0, 8)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              StatusChip(
                label: _getStatusLabel(order.status),
                color: _getStatusColor(order.status),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.local_laundry_service_outlined,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${order.services.length} services',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              Text(
                'KES ${order.totalPrice.toStringAsFixed(0)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => GoRouter.of(context).go('/order/${order.id}/tracking'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text(AppStrings.viewDetails),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
