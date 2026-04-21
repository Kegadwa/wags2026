import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wags_customer/config/theme/app_theme.dart';
import 'package:wags_customer/core/widgets.dart';
import 'package:wags_customer/features/map/data/providers/laundromat_provider.dart';

class ServiceSelectionPage extends ConsumerStatefulWidget {
  const ServiceSelectionPage({super.key});

  @override
  ConsumerState<ServiceSelectionPage> createState() =>
      _ServiceSelectionPageState();
}

class _ServiceSelectionPageState extends ConsumerState<ServiceSelectionPage> {
  final Set<int> _selectedServices = {};

  final List<_ServiceItem> _services = [
    _ServiceItem(
      title: 'Wash & Fold',
      subtitle: 'Professionally washed, dried & neatly folded',
      price: 'KES 500',
      icon: Icons.local_laundry_service_rounded,
    ),
    _ServiceItem(
      title: 'Dry Cleaning',
      subtitle: 'Gentle treatment for delicate fabrics',
      price: 'KES 800',
      icon: Icons.dry_cleaning_rounded,
    ),
    _ServiceItem(
      title: 'Ironing Only',
      subtitle: 'Crisp, wrinkle-free finish',
      price: 'KES 300',
      icon: Icons.iron_rounded,
    ),
    _ServiceItem(
      title: 'Express Wash',
      subtitle: 'Same-day turnaround, priority handling',
      price: 'KES 900',
      icon: Icons.bolt_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final laundromat = ref.watch(selectedLaundromat);

    if (laundromat == null) {
      return Scaffold(
        body: EmptyState(
          icon: Icons.store_outlined,
          title: 'No laundromat selected',
          subtitle: 'Please select a laundromat first',
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(laundromat.name),
        backgroundColor: AppColors.background,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(
                  'Select Services',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Choose the services you need for your laundry',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xl),
                ...List.generate(_services.length, (index) {
                  final service = _services[index];
                  final isSelected = _selectedServices.contains(index);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _PremiumServiceTile(
                      service: service,
                      isSelected: isSelected,
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedServices.remove(index);
                          } else {
                            _selectedServices.add(index);
                          }
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),

          // ── Bottom CTA ──
          Container(
            padding: EdgeInsets.only(
              left: AppSpacing.xl,
              right: AppSpacing.xl,
              top: AppSpacing.lg,
              bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
            ),
            decoration: BoxDecoration(
              color: AppColors.card,
              boxShadow: AppShadows.elevated,
            ),
            child: Column(
              children: [
                if (_selectedServices.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_selectedServices.length} service${_selectedServices.length > 1 ? 's' : ''} selected',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        Text(
                          _calculateTotal(),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                SizedBox(
                  height: 56,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _selectedServices.isEmpty
                        ? null
                        : () => GoRouter.of(context).go('/order/confirm'),
                    child: const Text('Proceed to Checkout'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _calculateTotal() {
    int total = 0;
    for (final index in _selectedServices) {
      final priceStr = _services[index].price.replaceAll(RegExp(r'[^0-9]'), '');
      total += int.tryParse(priceStr) ?? 0;
    }
    return 'KES $total';
  }
}

// ─────────────────────────────────────────────────────────────
//  Service Item Model
// ─────────────────────────────────────────────────────────────
class _ServiceItem {
  final String title;
  final String subtitle;
  final String price;
  final IconData icon;

  const _ServiceItem({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.icon,
  });
}

// ─────────────────────────────────────────────────────────────
//  Premium Service Tile
// ─────────────────────────────────────────────────────────────
class _PremiumServiceTile extends StatelessWidget {
  final _ServiceItem service;
  final bool isSelected;
  final VoidCallback onTap;

  const _PremiumServiceTile({
    required this.service,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.lightBlue : AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: isSelected ? 2 : 0,
          ),
          boxShadow: AppShadows.card,
        ),
        child: Row(
          children: [
            // Icon container
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withOpacity(0.1)
                    : AppColors.grey100,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                service.icon,
                color: isSelected ? AppColors.primary : AppColors.accent,
                size: 24,
              ),
            ),
            const SizedBox(width: AppSpacing.base),

            // Text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    service.subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),

            // Price + check
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  service.price,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: AppColors.white, size: 14)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
