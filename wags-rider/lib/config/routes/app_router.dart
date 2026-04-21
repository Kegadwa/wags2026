import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wags_rider/features/auth/presentation/pages/rider_login_page.dart';
import 'package:wags_rider/features/dashboard/presentation/pages/rider_dashboard_page.dart';
import 'package:wags_rider/features/earnings/presentation/pages/earnings_page.dart';
import 'package:wags_rider/features/orders/presentation/pages/order_details_page.dart';
import 'package:wags_rider/features/map/presentation/pages/rider_tracking_page.dart';
import 'package:wags_rider/features/auth/data/providers/rider_auth_provider.dart';

import 'package:wags_rider/features/auth/presentation/pages/rider_signup_page.dart';

final riderRouterProvider = Provider<GoRouter>((ref) {
  final isAuthenticated = ref.watch(isRiderAuthenticatedProvider);
  return GoRouter(
    initialLocation: isAuthenticated ? '/dashboard' : '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const RiderLoginPage(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const RiderSignupPage(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => RiderDashboardPage(),
      ),
      GoRoute(
        path: '/order-details/:orderId',
        builder: (context, state) {
          final orderId = state.pathParameters['orderId']!;
          final order = state.extra as Map<String, dynamic>;
          return OrderDetailsPage(orderId: orderId, order: order);
        },
      ),
      GoRoute(
        path: '/tracking/:orderId',
        builder: (context, state) {
          final orderId = state.pathParameters['orderId']!;
          final order = state.extra as Map<String, dynamic>;
          return RiderTrackingPage(orderId: orderId, order: order);
        },
      ),
      GoRoute(
        path: '/earnings',
        builder: (context, state) => EarningsPage(),
      ),
    ],
  );
});
