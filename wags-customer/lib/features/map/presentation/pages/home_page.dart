import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:wags_customer/config/theme/app_theme.dart';
import 'package:wags_customer/core/constants.dart';
import 'package:wags_customer/core/widgets.dart';
import 'package:wags_customer/features/auth/data/providers/auth_provider.dart';
import 'package:wags_customer/features/map/data/providers/laundromat_provider.dart';
import 'package:wags_customer/services/location_service.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  late GoogleMapController _mapController;
  Set<Marker> _markers = {};
  bool _sheetExpanded = false;
  late AnimationController _fabController;
  late Animation<double> _fabAnimation;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fabAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.easeOut),
    );
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _fabController.forward();
    });
  }

  void _initializeMap() async {
    final locationService = LocationService();
    final position = await locationService.getCurrentLocation();

    if (position != null && mounted) {
      _mapController.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(position.latitude, position.longitude),
            zoom: 15,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _fabController.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _mapController.setMapStyle(silverMapStyle);
    _initializeMap();
  }

  @override
  Widget build(BuildContext context) {
    final laundromatsAsync = ref.watch(laundromatsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: laundromatsAsync.when(
        data: (laundromats) {
          _markers = laundromats
              .map(
                (laundromat) => Marker(
                  markerId: MarkerId(laundromat.id),
                  position: LatLng(laundromat.latitude, laundromat.longitude),
                  infoWindow: InfoWindow(
                    title: laundromat.name,
                    snippet: '${laundromat.rating} ⭐',
                    onTap: () {
                      ref.read(selectedLaundromat.notifier).state = laundromat;
                      _showLaundromatSheet(context, laundromat);
                    },
                  ),
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
                ),
              )
              .toSet();

          return Stack(
            children: [
              // ── Full-screen Map ──
              GoogleMap(
                onMapCreated: _onMapCreated,
                initialCameraPosition: const CameraPosition(
                  target: LatLng(-1.286389, 36.817223),
                  zoom: AppConstants.defaultZoom,
                ),
                markers: _markers,
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
              ),

              // ── Top Bar: Greeting + Actions ──
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => GoRouter.of(context).go('/profile'),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            boxShadow: AppShadows.card,
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: AppColors.white,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Good ${_getGreeting()}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                            Text(
                              'Find Laundromats',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      // Notification bell
                      _TopBarButton(
                        icon: Icons.notifications_outlined,
                        onTap: () {},
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      // Logout
                      _TopBarButton(
                        icon: Icons.logout_rounded,
                        onTap: () {
                          ref.read(authProvider.notifier).signOut();
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // ── My Location FAB ──
              Positioned(
                right: AppSpacing.lg,
                bottom: 280,
                child: FadeTransition(
                  opacity: _fabAnimation,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.card,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.my_location_rounded,
                          color: AppColors.secondary),
                      onPressed: _initializeMap,
                    ),
                  ),
                ),
              ),

              // ── Bottom Sheet: Search + Stats ──
              _BottomBookingSheet(
                laundromatCount: laundromats.length,
                onSearchTap: () {
                  // In a real app, this would open a search delegate or full page.
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Search functionality coming soon')),
                  );
                },
              ),
            ],
          );
        },
        loading: () => _buildLoadingState(),
        error: (error, stackTrace) => Center(
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'Something went wrong',
            subtitle: 'Could not load laundromats',
            actionLabel: 'Retry',
            onActionPressed: () => ref.refresh(laundromatsProvider),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Stack(
      children: [
        // Placeholder map
        Container(color: AppColors.grey100),
        // Shimmer overlay
        const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                SkeletonShimmer(height: 44),
                Spacer(),
                SkeletonCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showLaundromatSheet(BuildContext context, dynamic laundromat) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: AppSpacing.xl),

            // Laundromat name
            Text(
              laundromat.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.sm),

            // Rating
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.primary, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${laundromat.rating}',
                        style:
                            Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: AppColors.primary,
                                ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '${laundromat.reviewCount} reviews',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Address
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: AppColors.textMuted, size: 18),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    laundromat.address,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),

            // Book button
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                GoRouter.of(context).go('/services');
              },
              child: const Text('Book Now'),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }
}

// ─────────────────────────────────────────────────────────────
//  Top Bar Glass Button
// ─────────────────────────────────────────────────────────────
class _TopBarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TopBarButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.card.withOpacity(0.95),
          shape: BoxShape.circle,
          boxShadow: AppShadows.card,
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 20),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Bottom Booking Sheet
// ─────────────────────────────────────────────────────────────
class _BottomBookingSheet extends StatelessWidget {
  final int laundromatCount;
  final VoidCallback onSearchTap;

  const _BottomBookingSheet({
    required this.laundromatCount,
    required this.onSearchTap,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: AppShadows.elevated,
        ),
        padding: EdgeInsets.only(
          top: AppSpacing.lg,
          left: AppSpacing.xl,
          right: AppSpacing.xl,
          bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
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

            // Search bar
            GestureDetector(
              onTap: onSearchTap,
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded,
                        color: AppColors.textMuted, size: 22),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      'Search laundromats...',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textMuted,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Stats row
            Row(
              children: [
                _StatPill(
                  icon: Icons.local_laundry_service_outlined,
                  label: '$laundromatCount nearby',
                  color: AppColors.secondary,
                ),
                const SizedBox(width: AppSpacing.md),
                _StatPill(
                  icon: Icons.access_time_rounded,
                  label: 'Open now',
                  color: AppColors.accent,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Stat Pill
// ─────────────────────────────────────────────────────────────
class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
