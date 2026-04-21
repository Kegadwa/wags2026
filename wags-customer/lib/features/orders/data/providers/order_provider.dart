import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wags_customer/features/auth/data/providers/auth_provider.dart';
import 'package:wags_customer/features/auth/domain/entities/user_model.dart';
import 'package:wags_customer/services/firebase_service.dart';
import 'package:wags_customer/services/providers.dart';

// Selected Services Provider
final selectedServicesProvider = StateProvider<List<ServiceModel>>((ref) => []);

// Order Creation State
class OrderNotifier extends StateNotifier<AsyncValue<void>> {
  final FirebaseService _firebaseService;

  OrderNotifier(this._firebaseService) : super(const AsyncValue.data(null));

  Future<void> createOrder({
    required String customerId,
    required String laundromatId,
    required List<String> services,
    required double pickupLat,
    required double pickupLng,
    required double deliveryLat,
    required double deliveryLng,
    required double totalPrice,
  }) async {
    state = const AsyncValue.loading();
    try {
      final orderId = FirebaseFirestore.instance.collection('orders').doc().id;
      final orderData = {
        'id': orderId,
        'customerId': customerId,
        'laundromatId': laundromatId,
        'services': services,
        'pickupLatitude': pickupLat,
        'pickupLongitude': pickupLng,
        'deliveryLatitude': deliveryLat,
        'deliveryLng': deliveryLng, // Corrected key to match Firestore common naming if needed, though previously it was pickupLongitude
        'pickupLocation': GeoPoint(pickupLat, pickupLng),
        'deliveryLocation': GeoPoint(deliveryLat, deliveryLng),
        'status': 'placed',
        'totalPrice': totalPrice,
        'createdAt': FieldValue.serverTimestamp(),
      };

      await _firebaseService.createOrder(
        orderId: orderId,
        orderData: orderData,
      );

      // NOTE: Rider assignment is now handled server-side via Cloud Functions
      // triggered on order creation.

      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }
}

final orderProvider = StateNotifierProvider<OrderNotifier, AsyncValue<void>>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return OrderNotifier(firebaseService);
});

// Customer Orders Stream
final customerOrdersProvider = StreamProvider<List<OrderModel>>((ref) async* {
  final authState = ref.watch(authProvider);
  final firebaseService = ref.watch(firebaseServiceProvider);

  final user = authState.whenData((user) => user).value;
  if (user == null) {
    yield [];
    return;
  }

  final ordersStream = firebaseService.getCustomerOrders(user.uid);
  await for (final snapshot in ordersStream) {
    final orders = snapshot.docs
        .map((doc) => OrderModel.fromJson(doc.data() as Map<String, dynamic>))
        .toList();
    yield orders;
  }
});
