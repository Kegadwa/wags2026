import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wags_customer/config/theme/app_theme.dart';
import 'package:wags_customer/core/widgets.dart';
import 'package:wags_customer/features/map/data/providers/laundromat_provider.dart';
// To get user ID via provider if available
import 'package:wags_customer/features/auth/data/providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ConfirmOrderPage extends ConsumerStatefulWidget {
  const ConfirmOrderPage({super.key});

  @override
  ConsumerState<ConfirmOrderPage> createState() => _ConfirmOrderPageState();
}

class _ConfirmOrderPageState extends ConsumerState<ConfirmOrderPage> {
  bool _isPlacingOrder = false;

  Future<void> _placeOrder() async {
    final laundromat = ref.read(selectedLaundromat);
    if (laundromat == null) return;

    setState(() => _isPlacingOrder = true);

    try {
      final authState = ref.read(authProvider);
      final user = authState.value;

      // Mock order data
      final orderData = {
        'customerId': user?.uid ?? 'test-customer-id',
        'customerName': user?.displayName ?? 'Test User',
        'customerEmail': user?.email ?? '',
        'customerPhone': '+254700000000',
        'laundromatId': laundromat.id,
        'laundromatName': laundromat.name,
        'status': 'placed',
        'createdAt': FieldValue.serverTimestamp(),
        'totalPrice': 1300.0,
        'pickupAddress': 'Nairobi, Kenya',
        'services': [
          {'name': 'Wash & Fold', 'price': 500, 'quantity': 1},
          {'name': 'Dry Cleaning', 'price': 800, 'quantity': 1},
        ],
      };

      final docRef =
          await FirebaseFirestore.instance.collection('orders').add(orderData);
      final orderId = docRef.id;
      await docRef.update({'id': orderId});

      if (mounted) {
        CustomSnackBar.showSuccess(context, 'Order placed successfully!');
        GoRouter.of(context).go('/order/$orderId/tracking');
      }
    } catch (e) {
      if (mounted) {
        CustomSnackBar.showError(context, 'Failed to place order: $e');
      }
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final laundromat = ref.watch(selectedLaundromat);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Confirm Order'),
        backgroundColor: AppColors.background,
      ),
      body: laundromat == null
          ? EmptyState(
              icon: Icons.store_outlined,
              title: 'No laundromat selected',
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Laundromat Card ──
                        WagsCard(
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.lightBlue,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                                child: const Icon(
                                  Icons.store_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.base),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      laundromat.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Nairobi, Kenya',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // ── Order Summary ──
                        Text(
                          'Order Summary',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.base),

                        WagsCard(
                          padding: const EdgeInsets.all(0),
                          child: Column(
                            children: [
                              _OrderLineItem(
                                name: 'Wash & Fold',
                                quantity: '1x',
                                price: 'KES 500',
                              ),
                              const Divider(height: 1, indent: 16, endIndent: 16),
                              _OrderLineItem(
                                name: 'Dry Cleaning',
                                quantity: '1x',
                                price: 'KES 800',
                              ),
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                decoration: BoxDecoration(
                                  color: AppColors.grey50,
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(AppRadius.lg),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Total',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      'KES 1,300',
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
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // ── Delivery Info ──
                        Text(
                          'Delivery Details',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.base),

                        WagsCard(
                          child: Column(
                            children: [
                              _InfoRow(
                                icon: Icons.location_on_outlined,
                                label: 'Pickup Address',
                                value: 'Nairobi, Kenya',
                              ),
                              const SizedBox(height: AppSpacing.md),
                              _InfoRow(
                                icon: Icons.schedule_outlined,
                                label: 'Estimated Time',
                                value: '45 — 60 min',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Bottom CTA ──
                Container(
                  padding: EdgeInsets.only(
                    left: AppSpacing.xl,
                    right: AppSpacing.xl,
                    top: AppSpacing.lg,
                    bottom:
                        MediaQuery.of(context).padding.bottom + AppSpacing.lg,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    boxShadow: AppShadows.elevated,
                  ),
                  child: SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isPlacingOrder ? null : _placeOrder,
                      child: _isPlacingOrder
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.white,
                              ),
                            )
                          : const Text('Place Order'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Order Line Item
// ─────────────────────────────────────────────────────────────
class _OrderLineItem extends StatelessWidget {
  final String name;
  final String quantity;
  final String price;

  const _OrderLineItem({
    required this.name,
    required this.quantity,
    required this.price,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.base,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              quantity,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(name, style: Theme.of(context).textTheme.titleMedium),
          ),
          Text(
            price,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Info Row
// ─────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textMuted, size: 20),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(value, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}
