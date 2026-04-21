import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wags_customer/features/auth/presentation/pages/login_page.dart';
import 'package:wags_customer/features/auth/presentation/pages/signup_page.dart';
import 'package:wags_customer/features/auth/data/providers/auth_provider.dart';
import 'package:wags_customer/features/map/presentation/pages/home_page.dart';
import 'package:wags_customer/features/orders/presentation/pages/order_history_page.dart';
import 'package:wags_customer/features/orders/presentation/pages/order_tracking_page.dart';
import 'package:wags_customer/features/orders/presentation/pages/service_selection_page.dart';
import 'package:wags_customer/features/orders/presentation/pages/confirm_order_page.dart';
import 'package:wags_customer/features/profile/presentation/pages/profile_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(isAuthenticatedProvider);
  
  return GoRouter(
    initialLocation: authState ? '/home' : '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupPage(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: '/services',
        builder: (context, state) => const ServiceSelectionPage(),
      ),
      GoRoute(
        path: '/order/confirm',
        builder: (context, state) => const ConfirmOrderPage(),
      ),
      GoRoute(
        path: '/orders',
        builder: (context, state) => const OrderHistoryPage(),
      ),
      GoRoute(
        path: '/order/:id/tracking',
        builder: (context, state) => OrderTrackingPage(
          orderId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfilePage(),
      ),
    ],
  );
});
