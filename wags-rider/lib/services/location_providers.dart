import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:logger/logger.dart';
import 'location_service.dart';
import 'permission_service.dart';
import 'firebase_realtime_service.dart';
import 'rider_tracking_service.dart';
import 'providers.dart';

// Permission Service
final permissionServiceProvider = Provider<PermissionService>((ref) {
  final logger = ref.watch(loggerProvider);
  return PermissionService(logger: logger);
});

// Location Service
final locationServiceProvider = Provider<LocationService>((ref) {
  final logger = ref.watch(loggerProvider);
  final permissionService = ref.watch(permissionServiceProvider);
  return LocationService(logger: logger, permissionService: permissionService);
});

// Firebase Realtime Service
final firebaseRealtimeServiceProvider = Provider<FirebaseRealtimeService>((ref) {
  final logger = ref.watch(loggerProvider);
  return FirebaseRealtimeService(logger: logger);
});

// Rider Tracking Service (main service for riders)
final riderTrackingServiceProvider = Provider<RiderTrackingService>((ref) {
  final locationService = ref.watch(locationServiceProvider);
  final realtimeService = ref.watch(firebaseRealtimeServiceProvider);
  final firebaseService = ref.watch(firebaseServiceProvider);
  final permissionService = ref.watch(permissionServiceProvider);
  final logger = ref.watch(loggerProvider);

  return RiderTrackingService(
    locationService: locationService,
    realtimeService: realtimeService,
    firebaseService: firebaseService,
    permissionService: permissionService,
    logger: logger,
  );
});

// Current Location
final currentLocationProvider = FutureProvider<Position?>((ref) async {
  final locationService = ref.watch(locationServiceProvider);
  return locationService.getCurrentLocation();
});

// Location Updates Stream (standard - for UI)
final locationUpdatesProvider = StreamProvider<TrackingPosition>((ref) {
  final locationService = ref.watch(locationServiceProvider);
  return locationService.getLocationUpdates(distanceFilterMeters: 5);
});

// Throttled Location Updates (for database writes - max 1/sec)
final throttledLocationUpdatesProvider = StreamProvider<TrackingPosition>((ref) {
  final locationService = ref.watch(locationServiceProvider);
  return locationService.getThrottledLocationUpdates(
    distanceFilterMeters: 5,
    throttleDuration: const Duration(seconds: 1),
  );
});

// Track order location from Firebase RTDB
final trackOrderLocationProvider = StreamProvider.family<Map<String, dynamic>?, String>((ref, orderId) {
  final realtimeService = ref.watch(firebaseRealtimeServiceProvider);
  return realtimeService.trackOrderLocation(orderId);
});

// Location permission status
final locationPermissionProvider = FutureProvider<bool>((ref) async {
  final permissionService = ref.watch(permissionServiceProvider);
  final permission = await permissionService.checkLocationPermission();
  return permissionService.isPermissionSufficient(permission);
});

// Location service enabled status
final locationServiceEnabledProvider = FutureProvider<bool>((ref) async {
  final permissionService = ref.watch(permissionServiceProvider);
  return permissionService.isLocationServiceEnabled();
});

// Rider Location Provider (UI mapping)
final riderLocationProvider = StreamProvider<TrackingPosition?>((ref) {
  final locationService = ref.watch(locationServiceProvider);
  return locationService.getLocationUpdates(distanceFilterMeters: 5);
});
