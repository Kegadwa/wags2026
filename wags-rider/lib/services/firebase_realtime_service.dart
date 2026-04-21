import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:logger/logger.dart';

/// Handles Firebase Realtime Database operations for live tracking
class FirebaseRealtimeService {
  final FirebaseDatabase _database;
  final Logger _logger;

  static const String _trackingPath = 'live_tracking';

  FirebaseRealtimeService({
    FirebaseDatabase? database,
    Logger? logger,
  })  : _database = database ?? FirebaseDatabase.instance,
        _logger = logger ?? Logger();

  /// Stream live tracking data for an order
  /// Returns a stream of tracking position data from Firebase RTDB
  Stream<Map<String, dynamic>?> trackOrderLocation(String orderId) {
    _logger.i('Listening to live tracking for order: $orderId');

    try {
      return _database
          .ref('$_trackingPath/$orderId')
          .onValue
          .map((event) {
            if (event.snapshot.value == null) {
              _logger.d('No tracking data for order: $orderId');
              return null;
            }
            
            final data = Map<String, dynamic>.from(
              event.snapshot.value as Map,
            );
            _logger.d('Received tracking update for $orderId: $data');
            return data;
          });
    } catch (e) {
      _logger.e('Error setting up tracking stream: $e');
      rethrow;
    }
  }

  /// Update rider's current position in RTDB
  /// Writes to /live_tracking/{orderId} with timestamp, lat, lng, bearing
  Future<void> updateRiderPosition({
    required String orderId,
    required double latitude,
    required double longitude,
    required double bearing,
    required double accuracy,
    required double speed,
  }) async {
    try {
      final updateData = {
        'lat': latitude,
        'lng': longitude,
        'bearing': bearing,
        'accuracy': accuracy,
        'speed': speed,
        'timestamp': ServerValue.timestamp,
      };

      _logger.d('Updating rider position for order $orderId: $updateData');

      await _database
          .ref('$_trackingPath/$orderId')
          .update(updateData)
          .timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              _logger.w('Timeout updating rider position for $orderId');
              throw TimeoutException(
                'Failed to update position within 5 seconds',
                const Duration(seconds: 5),
              );
            },
          );

      _logger.d('Position update successful for order $orderId');
    } catch (e) {
      _logger.e('Error updating rider position: $e');
      rethrow;
    }
  }

  /// End tracking session for an order
  Future<void> endTracking(String orderId) async {
    try {
      _logger.i('Ending tracking session for order: $orderId');
      await _database.ref('$_trackingPath/$orderId').remove();
      _logger.i('Tracking session ended for order: $orderId');
    } catch (e) {
      _logger.e('Error ending tracking: $e');
      rethrow;
    }
  }

  /// Check if tracking is active for an order
  Future<bool> isTrackingActive(String orderId) async {
    try {
      final snapshot = await _database.ref('$_trackingPath/$orderId').get();
      return snapshot.exists;
    } catch (e) {
      _logger.e('Error checking tracking status: $e');
      return false;
    }
  }

  /// Get last known position for an order
  Future<Map<String, dynamic>?> getLastKnownPosition(String orderId) async {
    try {
      _logger.d('Fetching last known position for order: $orderId');
      final snapshot = await _database.ref('$_trackingPath/$orderId').get();

      if (!snapshot.exists) {
        _logger.d('No tracking data found for order: $orderId');
        return null;
      }

      return Map<String, dynamic>.from(snapshot.value as Map);
    } catch (e) {
      _logger.e('Error fetching last known position: $e');
      return null;
    }
  }

  /// Fetch multiple orders tracking data (for fleet tracking)
  Future<Map<String, Map<String, dynamic>>> trackMultipleOrders(
    List<String> orderIds,
  ) async {
    _logger.i('Fetching multi-order tracking for ${orderIds.length} orders');

    try {
      final results = <String, Map<String, dynamic>>{};
      for (final orderId in orderIds) {
        final snapshot = await _database.ref('$_trackingPath/$orderId').get();
        if (snapshot.exists) {
          results[orderId] = Map<String, dynamic>.from(snapshot.value as Map);
        }
      }
      return results;
    } catch (e) {
      _logger.e('Error fetching multi-order tracking: $e');
      rethrow;
    }
  }
}
