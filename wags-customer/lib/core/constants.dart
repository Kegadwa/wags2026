class AppConstants {
  // App Info
  static const String appName = 'WAGs Customer';
  static const String appVersion = '1.0.0';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String laundromatsCollection = 'laundromats';
  static const String ordersCollection = 'orders';
  static const String ridersCollection = 'riders';
  static const String servicesCollection = 'services';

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

  // Pagination
  static const int pageSize = 10;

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
  static const String signup = 'Sign Up';
  static const String email = 'Email';
  static const String password = 'Password';
  static const String confirmPassword = 'Confirm Password';
  static const String forgotPassword = 'Forgot Password?';
  static const String dontHaveAccount = "Don't have an account?";
  static const String alreadyHaveAccount = 'Already have an account?';

  // Home
  static const String home = 'Home';
  static const String nearbyLaundromats = 'Nearby Laundromats';
  static const String selectService = 'Select Service';
  static const String bookNow = 'Book Now';

  // Orders
  static const String orders = 'Orders';
  static const String orderHistory = 'Order History';
  static const String noOrders = 'No orders yet';
  static const String viewDetails = 'View Details';
  static const String cancel = 'Cancel';
  static const String completed = 'Completed';

  // Map
  static const String currentLocation = 'Current Location';
  static const String pickupLocation = 'Pickup Location';
  static const String deliveryLocation = 'Delivery Location';

  // Profile
  static const String profile = 'Profile';
  static const String settings = 'Settings';
  static const String logout = 'Logout';
  static const String editProfile = 'Edit Profile';

  // Common
  static const String loading = 'Loading...';
  static const String error = 'Error';
  static const String retry = 'Retry';
  static const String ok = 'OK';
  static const String save = 'Save';
  static const String delete = 'Delete';
  static const String close = 'Close';
  static const String confirm = 'Confirm';
}
