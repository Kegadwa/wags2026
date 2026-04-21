import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:logger/logger.dart';
import 'package:wags_customer/core/repositories/tracking_repository.dart';

/// Provider for the tracking repository
final trackingRepositoryProvider = Provider<TrackingRepository>((ref) {
  final logger = Logger();
  return TrackingRepository(logger: logger);
});

/// Model for animated marker state
class AnimatedMarkerState {
  final LatLng currentPosition;
  final double bearing;
  final double speed;
  final DateTime lastUpdate;
  final bool isMoving;

  AnimatedMarkerState({
    required this.currentPosition,
    required this.bearing,
    required this.speed,
    required this.lastUpdate,
    this.isMoving = false,
  });

  AnimatedMarkerState copyWith({
    LatLng? currentPosition,
    double? bearing,
    double? speed,
    DateTime? lastUpdate,
    bool? isMoving,
  }) {
    return AnimatedMarkerState(
      currentPosition: currentPosition ?? this.currentPosition,
      bearing: bearing ?? this.bearing,
      speed: speed ?? this.speed,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      isMoving: isMoving ?? this.isMoving,
    );
  }
}

/// State notifier for managing map and marker animation
class MapStateNotifier extends StateNotifier<AsyncValue<AnimatedMarkerState>> {
  final String orderId;
  final TrackingRepository _trackingRepository;
  final Logger _logger;

  LatLng? _previousPosition;
  DateTime? _lastPositionTime;

  MapStateNotifier({
    required this.orderId,
    required TrackingRepository trackingRepository,
    required Logger logger,
  })  : _trackingRepository = trackingRepository,
        _logger = logger,
        super(
          const AsyncValue.loading(),
        ) {
    _initializeTracking();
  }

  /// Initialize tracking stream subscription
  void _initializeTracking() {
    _logger.i('Initializing tracking for order: $orderId');

    _trackingRepository.trackOrder(orderId).listen(
      (trackingData) {
        _logger.d(
          'Received tracking update: '
          'lat=${trackingData.position.latitude}, '
          'lng=${trackingData.position.longitude}, '
          'bearing=${trackingData.bearing}°',
        );

        final newState = AnimatedMarkerState(
          currentPosition: trackingData.position,
          bearing: trackingData.bearing,
          speed: trackingData.speed,
          lastUpdate: trackingData.timestamp,
          isMoving: trackingData.speed > 0.1,
        );

        state = AsyncValue.data(newState);
        _previousPosition = trackingData.position;
        _lastPositionTime = trackingData.timestamp;
      },
      onError: (error) {
        _logger.e('Error in tracking stream: $error');
        state = AsyncValue.error(error, StackTrace.current);
      },
      onDone: () {
        _logger.i('Tracking stream closed for order: $orderId');
      },
    );
  }

  /// Get interpolated position between previous and current location
  /// Used for smooth marker movement animation
  LatLng interpolatePosition(double fraction) {
    final currentData = state.value;

    if (_previousPosition == null) {
      return currentData?.currentPosition ?? const LatLng(0, 0);
    }

    final current = currentData?.currentPosition ?? _previousPosition!;

    final interpolatedLat = (_previousPosition!.latitude * (1 - fraction)) +
        (current.latitude * fraction);
    final interpolatedLng = (_previousPosition!.longitude * (1 - fraction)) +
        (current.longitude * fraction);

    return LatLng(interpolatedLat, interpolatedLng);
  }

  /// Calculate animation duration based on distance and speed
  Duration calculateAnimationDuration(double distanceMeters, double speedMps) {
    if (speedMps <= 0) {
      return const Duration(milliseconds: 1000);
    }

    final seconds = distanceMeters / speedMps;
    final clampedSeconds = seconds.clamp(0.3, 2.0); // 300ms to 2s

    return Duration(milliseconds: (clampedSeconds * 1000).toInt());
  }

  /// Dispose tracking resources
  @override
  void dispose() {
    _logger.i('Disposing tracking for order: $orderId');
    super.dispose();
  }
}

/// Riverpod provider for map state
final mapStateProvider = StateNotifierProvider.family<MapStateNotifier,
    AsyncValue<AnimatedMarkerState>, String>((ref, orderId) {
  final trackingRepository = ref.watch(trackingRepositoryProvider);
  final logger = Logger();

  final notifier = MapStateNotifier(
    orderId: orderId,
    trackingRepository: trackingRepository,
    logger: logger,
  );

  ref.onDispose(() {
    notifier.dispose();
  });

  return notifier;
});

/// Stream provider for tracking data (for real-time updates)
final orderTrackingStreamProvider =
    StreamProvider.family<OrderTrackingData, String>((ref, orderId) {
  final repository = ref.watch(trackingRepositoryProvider);
  return repository.trackOrder(orderId);
});

/// Stream provider for tracking status
final trackingStatusProvider =
    StreamProvider.family<bool, String>((ref, orderId) {
  final repository = ref.watch(trackingRepositoryProvider);
  return repository.watchTrackingStatus(orderId);
});

/// Future provider for initial position load
final initialPositionProvider =
    FutureProvider.family<OrderTrackingData?, String>((ref, orderId) async {
  final repository = ref.watch(trackingRepositoryProvider);
  return repository.getLastKnownPosition(orderId);
});
