import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wags_rider/services/firebase_service.dart';
import 'package:wags_rider/services/providers.dart';
import 'package:wags_rider/core/constants.dart';

// Rider Online Status Provider
class RiderStatusNotifier extends StateNotifier<bool> {
  final FirebaseService _firebaseService;
  final String riderId;

  RiderStatusNotifier(
    this._firebaseService,
    this.riderId,
  ) : super(false);

  Future<void> toggleOnlineStatus() async {
    try {
      final newStatus = !state;
      await _firebaseService.updateRiderOnlineStatus(
        riderId: riderId,
        isOnline: newStatus,
      );
      state = newStatus;
    } catch (e) {
      rethrow;
    }
  }
}

// Available Orders Provider
final availableOrdersProvider = StreamProvider.family<List<dynamic>, String>(
  (ref, laundromatId) async* {
    final firebaseService = ref.watch(firebaseServiceProvider);
    final ordersStream = firebaseService.getAvailableOrders(
      laundromatId: laundromatId,
    );

    await for (final snapshot in ordersStream) {
      yield snapshot.docs.map((doc) => doc.data()).toList();
    }
  },
);

// Accept Order Provider
class OrderNotifier extends StateNotifier<AsyncValue<void>> {
  final FirebaseService _firebaseService;

  OrderNotifier(this._firebaseService) : super(const AsyncValue.data(null));

  Future<void> acceptOrder({
    required String orderId,
    required String riderId,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _firebaseService.acceptOrder(
        orderId: orderId,
        riderId: riderId,
      );
      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _firebaseService.updateOrderStatus(
        orderId: orderId,
        status: status,
      );
      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }
}

final riderOrderProvider = StateNotifierProvider<OrderNotifier, AsyncValue<void>>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return OrderNotifier(firebaseService);
});
