import 'dart:async';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'package:logger/logger.dart';
import 'permission_service.dart';

/// Model for tracking position data with bearing
class TrackingPosition {
  final double latitude;
  final double longitude;
  final double bearing;
  final double accuracy;
  final double speed;
  final DateTime timestamp;

  TrackingPosition({
    required this.latitude,
    required this.longitude,
    required this.bearing,
    required this.accuracy,
    required this.speed,
    required this.timestamp,
  });

  factory TrackingPosition.fromGeolocatorPosition(Position position) {
    return TrackingPosition(
      latitude: position.latitude,
      longitude: position.longitude,
      bearing: position.heading,
      accuracy: position.accuracy,
      speed: position.speed,
      timestamp: position.timestamp ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lat': latitude,
      'lng': longitude,
      'bearing': bearing,
      'accuracy': accuracy,
      'speed': speed,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

/// High-performance location service with throttling and bearing calculation
class LocationService {
  final Logger _logger;
  final PermissionService _permissionService;

  LocationService({
    Logger? logger,
    PermissionService? permissionService,
  })  : _logger = logger ?? Logger(),
        _permissionService = permissionService ?? PermissionService();

  Future<Position?> getCurrentLocation() async {
    try {
      _logger.i('Requesting current location...');
      final permission = await _permissionService.checkLocationPermission();

      if (!_permissionService.isPermissionSufficient(permission)) {
        _logger.w('Insufficient location permission: $permission');
        return null;
      }

      final isEnabled = await _permissionService.isLocationServiceEnabled();
      if (!isEnabled) {
        _logger.w('Location service is disabled');
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _logger.i(
        'Current location: ${position.latitude}, ${position.longitude}, '
        'bearing: ${position.heading}°',
      );
      return position;
    } catch (e) {
      _logger.e('Error getting current location: $e');
      return null;
    }
  }

  /// Get high-accuracy location stream with 5m distance filter (as per requirements)
  /// Applies throttle mechanism to prevent excessive database writes
  Stream<TrackingPosition> getThrottledLocationUpdates({
    int distanceFilterMeters = 5,
    Duration throttleDuration = const Duration(seconds: 1),
  }) {
    _logger.i(
      'Starting throttled location updates (filter: ${distanceFilterMeters}m, '
      'throttle: ${throttleDuration.inSeconds}s)...',
    );

    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
      ),
    )
        .map((position) => TrackingPosition.fromGeolocatorPosition(position))
        .throttle(throttleDuration);
  }

  /// Standard location updates without throttle (for UI updates)
  Stream<TrackingPosition> getLocationUpdates({
    int distanceFilterMeters = 5,
  }) {
    _logger.i('Starting location updates stream (filter: ${distanceFilterMeters}m)...');
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
      ),
    ).map((position) => TrackingPosition.fromGeolocatorPosition(position));
  }

  /// Calculate bearing between two points (for route direction)
  double calculateBearing({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    final dLon = endLng - startLng;
    final y = Math.sin(Math.toRadians(dLon)) * Math.cos(Math.toRadians(endLat));
    final x = Math.cos(Math.toRadians(startLat)) * Math.sin(Math.toRadians(endLat)) -
        Math.sin(Math.toRadians(startLat)) * Math.cos(Math.toRadians(endLat)) * Math.cos(Math.toRadians(dLon));
    double bearing = Math.toDegrees(Math.atan2(y, x));
    bearing = (bearing + 360) % 360;
    return bearing;
  }

  Future<double> calculateDistance({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) async {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  Future<bool> isLocationServiceEnabled() {
    return _permissionService.isLocationServiceEnabled();
  }

  Future<LocationPermission> getLocationPermission() {
    return _permissionService.checkLocationPermission();
  }

  Future<LocationPermission> requestLocationPermission() {
    return _permissionService.requestLocationPermission();
  }
}

/// Extension to add throttle operator to streams
extension StreamThrottle<T> on Stream<T> {
  Stream<T> throttle(Duration duration) {
    Timer? timer;
    return where((_) {
      if (timer == null) {
        timer = Timer(duration, () => timer = null);
        return true;
      }
      return false;
    });
  }
}

/// Simple Math utility for bearing calculations
class Math {
  static double toRadians(double degrees) => degrees * (3.141592653589793 / 180);
  static double toDegrees(double radians) => radians * (180 / 3.141592653589793);
  static double sin(double radians) => math.sin(radians);
  static double cos(double radians) => math.cos(radians);
  static double atan2(double y, double x) => math.atan2(y, x);
}
