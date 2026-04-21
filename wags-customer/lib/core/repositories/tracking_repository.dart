import 'package:firebase_database/firebase_database.dart';
import 'package:logger/logger.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Model for tracking position data
class OrderTrackingData {
  final LatLng position;
  final double bearing;
  final double accuracy;
  final double speed;
  final DateTime timestamp;
  final bool isActive;

  OrderTrackingData({
    required this.position,
    required this.bearing,
    required this.accuracy,
    required this.speed,
    required this.timestamp,
    this.isActive = true,
  });

  factory OrderTrackingData.fromJson(Map<String, dynamic> json) {
    // Handle timestamp - can be int (milliseconds) or String
    DateTime parseTimestamp(dynamic ts) {
      if (ts is int) {
        return DateTime.fromMillisecondsSinceEpoch(ts);
      } else if (ts is String) {
        return DateTime.tryParse(ts) ?? DateTime.now();
      }
      return DateTime.now();
    }

    return OrderTrackingData(
      position: LatLng(
        (json['lat'] as num).toDouble(),
        (json['lng'] as num).toDouble(),
      ),
      bearing: (json['bearing'] as num?)?.toDouble() ?? 0.0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
      speed: (json['speed'] as num?)?.toDouble() ?? 0.0,
      timestamp: parseTimestamp(json['timestamp']),
    );
  }

  OrderTrackingData copyWith({
    LatLng? position,
    double? bearing,
    double? accuracy,
    double? speed,
    DateTime? timestamp,
    bool? isActive,
  }) {
    return OrderTrackingData(
      position: position ?? this.position,
      bearing: bearing ?? this.bearing,
      accuracy: accuracy ?? this.accuracy,
      speed: speed ?? this.speed,
      timestamp: timestamp ?? this.timestamp,
      isActive: isActive ?? this.isActive,
    );
  }
}

/// Repository for managing order tracking data from Firebase RTDB
class TrackingRepository {
  final FirebaseDatabase _database;
  final Logger _logger;

  static const String _trackingPath = 'live_tracking';

  TrackingRepository({
    FirebaseDatabase? database,
    Logger? logger,
  })  : _database = database ?? FirebaseDatabase.instance,
        _logger = logger ?? Logger();

  /// Stream tracking data for an order
  /// Returns a continuous stream of OrderTrackingData as the rider moves
  Stream<OrderTrackingData> trackOrder(String orderId) {
    _logger.i('Starting to track order: $orderId');

    try {
      return _database
          .ref('$_trackingPath/$orderId')
          .onValue
          .asyncMap<OrderTrackingData>((event) async {
            if (event.snapshot.value == null) {
              _logger.d('No tracking data available for order: $orderId');
              // Return last known position or default
              throw Exception('No tracking data available');
            }

            try {
              final data = Map<String, dynamic>.from(
                event.snapshot.value as Map,
              );
              _logger.d('Received tracking data for $orderId');
              return OrderTrackingData.fromJson(data);
            } catch (e) {
              _logger.e('Error parsing tracking data: $e');
              rethrow;
            }
          })
          .handleError((error) {
            _logger.e('Error in tracking stream for $orderId: $error');
          });
    } catch (e) {
      _logger.e('Error setting up tracking stream: $e');
      rethrow;
    }
  }

  /// Get last known position without streaming
  Future<OrderTrackingData?> getLastKnownPosition(String orderId) async {
    try {
      _logger.d('Fetching last known position for order: $orderId');
      final snapshot = await _database.ref('$_trackingPath/$orderId').get();

      if (!snapshot.exists) {
        _logger.d('No tracking data found for order: $orderId');
        return null;
      }

      final data = Map<String, dynamic>.from(snapshot.value as Map);
      return OrderTrackingData.fromJson(data);
    } catch (e) {
      _logger.e('Error fetching last known position: $e');
      return null;
    }
  }

  /// Check if tracking is currently active for an order
  Future<bool> isTrackingActive(String orderId) async {
    try {
      final snapshot = await _database.ref('$_trackingPath/$orderId').get();
      return snapshot.exists;
    } catch (e) {
      _logger.e('Error checking tracking status: $e');
      return false;
    }
  }

  /// Get tracking history (last N positions) - optional for analytics
  Future<List<OrderTrackingData>> getTrackingHistory(String orderId) async {
    try {
      _logger.d('Fetching tracking history for order: $orderId');
      final snapshot = await _database.ref('$_trackingPath/$orderId/history').get();

      if (!snapshot.exists) {
        return [];
      }

      final history = (snapshot.value as List<dynamic>)
          .map((item) => OrderTrackingData.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();

      return history;
    } catch (e) {
      _logger.e('Error fetching tracking history: $e');
      return [];
    }
  }

  /// Listen to tracking status changes
  Stream<bool> watchTrackingStatus(String orderId) {
    _logger.i('Watching tracking status for order: $orderId');

    return _database
        .ref('$_trackingPath/$orderId')
        .onValue
        .map((event) => event.snapshot.exists)
        .distinct()
        .handleError((error) {
          _logger.e('Error in status stream: $error');
        });
  }
}
