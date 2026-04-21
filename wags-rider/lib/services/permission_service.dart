import 'package:geolocator/geolocator.dart';
import 'package:logger/logger.dart';

/// Handles all location permission requests and checks
class PermissionService {
  final Logger _logger;

  PermissionService({Logger? logger}) : _logger = logger ?? Logger();

  /// Check current location permission status
  Future<LocationPermission> checkLocationPermission() async {
    try {
      final permission = await Geolocator.checkPermission();
      _logger.d('Location permission status: $permission');
      return permission;
    } catch (e) {
      _logger.e('Error checking location permission: $e');
      return LocationPermission.denied;
    }
  }

  /// Request location permission with proper error handling
  Future<LocationPermission> requestLocationPermission() async {
    try {
      _logger.i('Requesting location permission...');
      final permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.deniedForever) {
        _logger.w('Location permission denied forever. User must change in settings.');
        return LocationPermission.deniedForever;
      }

      if (permission == LocationPermission.denied) {
        _logger.w('Location permission denied by user.');
        return LocationPermission.denied;
      }

      _logger.i('Location permission granted: $permission');
      return permission;
    } catch (e) {
      _logger.e('Error requesting location permission: $e');
      return LocationPermission.denied;
    }
  }

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      _logger.d('Location service enabled: $enabled');
      return enabled;
    } catch (e) {
      _logger.e('Error checking location service: $e');
      return false;
    }
  }

  /// Request to enable location services (Android/iOS specific)
  Future<bool> requestLocationService() async {
    try {
      _logger.i('Requesting user to enable location service...');
      return await Geolocator.openLocationSettings();
    } catch (e) {
      _logger.e('Error opening location settings: $e');
      return false;
    }
  }

  /// Get human-readable permission status
  String getPermissionMessage(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.denied:
        return 'Location permission is required for delivery tracking';
      case LocationPermission.deniedForever:
        return 'Location permission is permanently denied. Please enable it in app settings';
      case LocationPermission.whileInUse:
        return 'Location permission granted (while in use)';
      case LocationPermission.always:
        return 'Location permission granted (always)';
      case LocationPermission.unableToDetermine:
        return 'Unable to determine location permission status';
    }
  }

  /// Validate if permission is sufficient for tracking
  bool isPermissionSufficient(LocationPermission permission) {
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }
}
