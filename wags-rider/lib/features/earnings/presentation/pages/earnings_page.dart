import 'package:flutter/material.dart';
import 'package:wags_rider/config/theme/app_theme.dart';
import 'package:wags_rider/core/constants.dart';
import 'package:wags_rider/core/widgets.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EarningsPage extends StatefulWidget {
  const EarningsPage({Key? key}) : super(key: key);

  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends State<EarningsPage>
    with SingleTickerProviderStateMixin {
  int _selectedPeriodIndex = 0;
  final List<String> _periods = ['Today', 'This Week', 'This Month', 'All Time'];
  late AnimationController _chartAnimController;
  late Animation<double> _chartAnimation;

  @override
  void initState() {
    super.initState();
    _chartAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _chartAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _chartAnimController, curve: Curves.easeOutCubic),
    );
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _chartAnimController.forward();
    });
    _fetchEarnings();
  }

  double _todayEarnings = 0;
  double _totalEarnings = 0;
  int _completedOrders = 0;
  bool _isLoading = true;

  Future<void> _fetchEarnings() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance.collection('riders').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data()!;
          setState(() {
            _totalEarnings = (data['totalEarnings'] ?? 0).toDouble();
            _completedOrders = data['completedOrders'] ?? 0;
            // For demo, we set today's earnings as a fraction
            _todayEarnings = _totalEarnings > 0 ? _totalEarnings * 0.1 : 0.0;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching earnings: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _chartAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text(AppStrings.earnings)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.earnings),
        backgroundColor: AppColors.background,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero Earnings Card ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.secondary],
                ),
                borderRadius: BorderRadius.circular(AppRadius.xl),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.25),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.todayEarnings,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.white.withOpacity(0.7),
                            ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.trending_up_rounded,
                                color: AppColors.white, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              '+12%',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${AppStrings.KES} ${_todayEarnings.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 40,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  Row(
                    children: [
                      _MiniStat(
                        icon: Icons.check_circle_outline_rounded,
                        label: '$_completedOrders orders',
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      _MiniStat(
                        icon: Icons.schedule_rounded,
                        label: '6.2 hrs online',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // ── Total Earnings Card ──
            WagsCard(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.base),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.totalEarnings,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          '${AppStrings.KES} ${_totalEarnings.toStringAsFixed(0)}',
                          style:
                              Theme.of(context).textTheme.headlineMedium?.copyWith(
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
            const SizedBox(height: AppSpacing.xxl),

            // ── Filter Chips ──
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _periods.asMap().entries.map((entry) {
                  final isSelected = _selectedPeriodIndex == entry.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedPeriodIndex = entry.key);
                        _chartAnimController.reset();
                        _chartAnimController.forward();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.grey100,
                          borderRadius:
                              BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          entry.value,
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                color: isSelected
                                    ? AppColors.white
                                    : AppColors.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // ── Bar Chart ──
            Text(
              'Earnings Overview',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.base),
            WagsCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: AnimatedBuilder(
                animation: _chartAnimation,
                builder: (context, child) {
                  return SizedBox(
                    height: 200,
                    child: _BarChart(animationValue: _chartAnimation.value),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),

            // ── Recent Earnings ──
            Text(
              'Recent Earnings',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.base),
            ..._buildEarningsItems(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildEarningsItems(BuildContext context) {
    final items = [
      {'order': 'Order #ABC123', 'amount': 450.0, 'time': '2 hours ago'},
      {'order': 'Order #DEF456', 'amount': 350.0, 'time': '4 hours ago'},
      {'order': 'Order #GHI789', 'amount': 500.0, 'time': '6 hours ago'},
      {'order': 'Order #JKL012', 'amount': 400.0, 'time': '8 hours ago'},
    ];

    return items
        .map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: WagsCard(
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
                      Icons.receipt_long_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['order']! as String,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          item['time']! as String,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '+ ${AppStrings.KES} ${(item['amount'] as double).toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          ),
        )
        .toList();
  }
}

// ─────────────────────────────────────────────────────────────
//  Mini Stat (inside hero card)
// ─────────────────────────────────────────────────────────────
class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniStat({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.white.withOpacity(0.7), size: 16),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.white.withOpacity(0.8),
              ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Vertical Bar Chart (primary + accent shades)
// ─────────────────────────────────────────────────────────────
class _BarChart extends StatelessWidget {
  final double animationValue;

  const _BarChart({required this.animationValue});

  @override
  Widget build(BuildContext context) {
    final data = [
      {'label': 'Mon', 'value': 0.6},
      {'label': 'Tue', 'value': 0.45},
      {'label': 'Wed', 'value': 0.8},
      {'label': 'Thu', 'value': 0.35},
      {'label': 'Fri', 'value': 0.95},
      {'label': 'Sat', 'value': 0.7},
      {'label': 'Sun', 'value': 0.5},
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: data.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        final value = item['value'] as double;
        final isHighest = value >= 0.9;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Value label
                AnimatedOpacity(
                  opacity: animationValue,
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    '${(value * 5000).toInt()}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 9,
                        ),
                  ),
                ),
                const SizedBox(height: 4),
                // Bar
                AnimatedContainer(
                  duration: Duration(milliseconds: 400 + (index * 60)),
                  curve: Curves.easeOutCubic,
                  height: 140 * value * animationValue,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: isHighest
                          ? [AppColors.primary, AppColors.accent]
                          : [
                              AppColors.primary.withOpacity(0.7),
                              AppColors.accent.withOpacity(0.5),
                            ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Day label
                Text(
                  item['label'] as String,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
