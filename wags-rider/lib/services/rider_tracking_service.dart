import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wags_rider/core/constants.dart';
import 'dart:async';
import 'package:logger/logger.dart';
import 'location_service.dart';
import 'firebase_realtime_service.dart';
import 'permission_service.dart';
import 'firebase_service.dart';

/// Manages the complete rider tracking workflow
/// Handles location streaming, throttling, and database updates
class RiderTrackingService {
  final LocationService _locationService;
  final FirebaseRealtimeService _realtimeService;
  final FirebaseService _firebaseService;
  final PermissionService _permissionService;
  final Logger _logger;

  StreamSubscription<TrackingPosition>? _locationSubscription;
  String? _currentOrderId;
  bool _isTracking = false;

  RiderTrackingService({
    required LocationService locationService,
    required FirebaseRealtimeService realtimeService,
    required FirebaseService firebaseService,
    required PermissionService permissionService,
    Logger? logger,
  })  : _locationService = locationService,
        _realtimeService = realtimeService,
        _firebaseService = firebaseService,
        _permissionService = permissionService,
        _logger = logger ?? Logger();

  /// Check if tracking is currently active
  bool get isTracking => _isTracking;

  /// Get current order ID being tracked
  String? get currentOrderId => _currentOrderId;

  /// Start tracking rider location for an order
  /// Returns true if tracking started successfully, false otherwise
  Future<bool> startTracking(String orderId) async {
    if (_isTracking) {
      _logger.w('Tracking already active for order: $_currentOrderId');
      return false;
    }

    try {
      _logger.i('Starting location tracking for order: $orderId');

      // Verify location permissions
      final permission = await _permissionService.checkLocationPermission();
      if (!_permissionService.isPermissionSufficient(permission)) {
        _logger.e('Insufficient location permissions');
        return false;
      }

      // Verify location service is enabled
      final isEnabled = await _permissionService.isLocationServiceEnabled();
      if (!isEnabled) {
        _logger.e('Location service is disabled');
        return false;
      }

      _currentOrderId = orderId;
      _isTracking = true;

      // Subscribe to throttled location updates (max 1/second)
      _locationSubscription =
          _locationService.getThrottledLocationUpdates().listen(
        (position) async {
          if (_isTracking && _currentOrderId == orderId) {
            await _updateTracking(position, orderId);
          }
        },
        onError: (error) {
          _logger.e('Error in location stream: $error');
          _isTracking = false;
        },
        onDone: () {
          _logger.i('Location stream closed');
          _isTracking = false;
        },
      );

      _logger.i('Location tracking started successfully for order: $orderId');
      return true;
    } catch (e) {
      _logger.e('Error starting tracking: $e');
      _isTracking = false;
      return false;
    }
  }

  /// Stop tracking and clean up resources
  Future<void> stopTracking() async {
    try {
      _logger.i('Stopping location tracking for order: $_currentOrderId');

      await _locationSubscription?.cancel();
      _locationSubscription = null;

      if (_currentOrderId != null) {
        // End tracking session in Firebase
        await _realtimeService.endTracking(_currentOrderId!);
      }

      _isTracking = false;
      _currentOrderId = null;

      _logger.i('Location tracking stopped successfully');
    } catch (e) {
      _logger.e('Error stopping tracking: $e');
      _isTracking = false;
    }
  }

  /// Pause tracking (without ending the session)
  void pauseTracking() {
    _locationSubscription?.pause();
    _isTracking = false;
    _logger.i('Location tracking paused for order: $_currentOrderId');
  }

  /// Resume tracking after pause
  void resumeTracking() {
    if (_currentOrderId != null) {
      _locationSubscription?.resume();
      _isTracking = true;
      _logger.i('Location tracking resumed for order: $_currentOrderId');
    }
  }

  /// Update tracking data in Firebase RTDB and Firestore
  Future<void> _updateTracking(TrackingPosition position, String orderId) async {
    try {
      // 1. Update RTDB for real-time customer tracking
      await _realtimeService.updateRiderPosition(
        orderId: orderId,
        latitude: position.latitude,
        longitude: position.longitude,
        bearing: position.bearing,
        accuracy: position.accuracy,
        speed: position.speed,
      );

      // 2. Update Firestore riders collection (for general availability/nearby search)
      final user = _firebaseService.getCurrentUser();
      if (user != null) {
        await _firebaseService.updateRiderLocation(
          riderId: user.uid,
          latitude: position.latitude,
          longitude: position.longitude,
        );
        
        // 3. Update Firestore orders collection (required by Part 1.3)
        await _firebaseService.updateOrderRiderLocation(
          orderId: orderId,
          latitude: position.latitude,
          longitude: position.longitude,
        );
      }

      _logger.d(
        'Tracking data updated for $orderId: '
        'lat=${position.latitude}, lng=${position.longitude}',
      );
    } catch (e) {
      _logger.e('Error updating tracking data: $e');
    }
  }

  /// Get current tracking status
  Future<bool> getTrackingStatus(String orderId) async {
    try {
      return await _realtimeService.isTrackingActive(orderId);
    } catch (e) {
      _logger.e('Error checking tracking status: $e');
      return false;
    }
  }

  /// Request permission if needed and start tracking
  Future<bool> requestPermissionAndStartTracking(String orderId) async {
    try {
      _logger.i('Requesting location permission for tracking...');

      var permission = await _permissionService.checkLocationPermission();

      if (!_permissionService.isPermissionSufficient(permission)) {
        permission = await _permissionService.requestLocationPermission();
      }

      if (!_permissionService.isPermissionSufficient(permission)) {
        _logger.w('User denied location permission');
        return false;
      }

      // Check if location service is enabled
      var isServiceEnabled = await _permissionService.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        _logger.i('Requesting user to enable location service...');
        isServiceEnabled = await _permissionService.requestLocationService();
      }

      if (!isServiceEnabled) {
        _logger.w('Location service is still disabled');
        return false;
      }

      return startTracking(orderId);
    } catch (e) {
      _logger.e('Error in permission request: $e');
      return false;
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    await stopTracking();
  }
}
