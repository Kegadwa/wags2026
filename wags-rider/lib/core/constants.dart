class AppConstants {
  // App Info
  static const String appName = 'WAGs Rider';
  static const String appVersion = '1.0.0';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String ridersCollection = 'riders';
  static const String ordersCollection = 'orders';
  static const String laundromatsCollection = 'laundromats';

  // Error Messages
  static const String genericErrorMessage = 'Something went wrong. Please try again.';
  static const String networkErrorMessage = 'Network error. Please check your connection.';
  static const String authErrorMessage = 'Authentication failed. Please try again.';

  // Timeout
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration mapAnimationDuration = Duration(milliseconds: 500);

  // Map
  static const double defaultZoom = 14.0;
  static const double markerZoom = 16.0;

  // Order Status
  static const String orderStatusPlaced = 'placed';
  static const String orderStatusAssigned = 'assigned';
  static const String orderStatusPickedUp = 'picked_up';
  static const String orderStatusWashing = 'washing';
  static const String orderStatusOutForDelivery = 'out_for_delivery';
  static const String orderStatusDelivered = 'delivered';
  static const String orderStatusCancelled = 'cancelled';
}

class AppStrings {
  // Auth
  static const String login = 'Login';
  static const String email = 'Email';
  static const String password = 'Password';
  static const String forgotPassword = 'Forgot Password?';

  // Dashboard
  static const String dashboard = 'Dashboard';
  static const String goOnline = 'Go Online';
  static const String goOffline = 'Go Offline';
  static const String availableOrders = 'Available Orders';
  static const String noOrders = 'No orders available';

  // Orders
  static const String orders = 'Orders';
  static const String acceptOrder = 'Accept Order';
  static const String rejectOrder = 'Reject Order';
  static const String pickupLocation = 'Pickup Location';
  static const String deliveryLocation = 'Delivery Location';
  static const String startPickup = 'Start Pickup';
  static const String completeDelivery = 'Complete Delivery';

  // Earnings
  static const String earnings = 'Earnings';
  static const String todayEarnings = "Today's Earnings";
  static const String totalEarnings = 'Total Earnings';
  static const String KES = 'KES';

  // Map
  static const String currentLocation = 'Current Location';
  static const String navigateToPickup = 'Navigate to Pickup';
  static const String navigateToDelivery = 'Navigate to Delivery';

  // Profile
  static const String profile = 'Profile';
  static const String settings = 'Settings';
  static const String logout = 'Logout';

  // Common
  static const String loading = 'Loading...';
  static const String error = 'Error';
  static const String retry = 'Retry';
  static const String ok = 'OK';
  static const String cancel = 'Cancel';
  static const String confirm = 'Confirm';
}
