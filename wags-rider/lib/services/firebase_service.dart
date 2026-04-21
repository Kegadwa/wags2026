import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:logger/logger.dart';
import 'package:wags_rider/core/constants.dart';

class FirebaseService {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firebaseFirestore;
  final GoogleSignIn _googleSignIn;
  final Logger _logger;

  FirebaseService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firebaseFirestore,
    GoogleSignIn? googleSignIn,
    Logger? logger,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firebaseFirestore = firebaseFirestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn(),
        _logger = logger ?? Logger();

  // Auth Methods
  Future<UserCredential> signInWithGoogle() async {
    try {
      _logger.i('Starting Google Sign-In (Rider)');
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Google Sign-In cancelled by user');
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _firebaseAuth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        // Map Google profile to Rider data
        final String displayName = user.displayName ?? 'Rider';
        final List<String> nameParts = displayName.split(' ');
        final String firstName = nameParts.length > 1 ? nameParts.first : displayName;
        final String lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

        // Save/Merge to riders collection
        await saveRiderData(
          riderId: user.uid,
          riderData: {
            'email': user.email,
            'firstName': firstName,
            'lastName': lastName,
            'profileImageUrl': user.photoURL,
            'phoneNumber': user.phoneNumber,
            'updatedAt': FieldValue.serverTimestamp(),
            'role': 'rider',
          },
        );
      }

      return userCredential;
    } catch (e) {
      _logger.e('Google Sign-In failed: $e');
      rethrow;
    }
  }

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phoneNumber,
  }) async {
    try {
      _logger.i('Signing up rider with email: $email');
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = userCredential.user;
      if (user != null) {
        await saveRiderData(
          riderId: user.uid,
          riderData: {
            'email': email,
            'firstName': firstName,
            'lastName': lastName,
            'phoneNumber': phoneNumber,
            'role': 'rider',
            'isOnline': false,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      }
      return userCredential;
    } on FirebaseAuthException catch (e) {
      _logger.e('Rider sign up failed: ${e.message}');
      rethrow;
    }
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      _logger.i('Signing in with email: $email');
      return await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      _logger.e('Sign in failed: ${e.message}');
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      _logger.i('Signing out');
      await _firebaseAuth.signOut();
    } catch (e) {
      _logger.e('Sign out failed: $e');
      rethrow;
    }
  }

  User? getCurrentUser() {
    return _firebaseAuth.currentUser;
  }

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Firestore Methods
  Future<void> saveRiderData({
    required String riderId,
    required Map<String, dynamic> riderData,
  }) async {
    try {
      _logger.i('Saving rider data for: $riderId');
      await _firebaseFirestore
          .collection(AppConstants.ridersCollection)
          .doc(riderId)
          .set(riderData, SetOptions(merge: true));
    } catch (e) {
      _logger.e('Failed to save rider data: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getRiderData(String riderId) async {
    try {
      _logger.i('Fetching rider data for: $riderId');
      final doc = await _firebaseFirestore
          .collection(AppConstants.ridersCollection)
          .doc(riderId)
          .get();
      return doc.data();
    } catch (e) {
      _logger.e('Failed to fetch rider data: $e');
      rethrow;
    }
  }

  // Available Orders for Rider
  Stream<QuerySnapshot> getAvailableOrders({
    required String laundromatId,
  }) {
    _logger.i('Loading available orders for laundromat: $laundromatId');
    return _firebaseFirestore
        .collection(AppConstants.ordersCollection)
        .where('laundromatId', isEqualTo: laundromatId)
        .where('status', isEqualTo: AppConstants.orderStatusPlaced)
        .snapshots();
  }

  // Accepted Orders by Rider
  Stream<QuerySnapshot> getRiderOrders(String riderId) {
    _logger.i('Loading orders for rider: $riderId');
    return _firebaseFirestore
        .collection(AppConstants.ordersCollection)
        .where('riderId', isEqualTo: riderId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> acceptOrder({
    required String orderId,
    required String riderId,
  }) async {
    try {
      _logger.i('Attempting to accept order: $orderId by rider: $riderId');
      
      final orderRef = _firebaseFirestore.collection(AppConstants.ordersCollection).doc(orderId);
      final riderRef = _firebaseFirestore.collection(AppConstants.ridersCollection).doc(riderId);

      await _firebaseFirestore.runTransaction((transaction) async {
        final orderSnapshot = await transaction.get(orderRef);
        
        if (!orderSnapshot.exists) {
          throw Exception('Order does not exist');
        }

        final orderData = orderSnapshot.data() as Map<String, dynamic>;
        final currentStatus = orderData['status'];
        final currentRiderId = orderData['riderId'];

        // Double-assignment protection: Only allow if riderId is null or if it was already assigned to this rider
        if (currentRiderId != null && currentRiderId != riderId) {
          throw Exception('Order already assigned to another rider');
        }

        // State Machine check: Only allow transition to 'accepted' if status is 'placed' or 'assigned'
        if (currentStatus != AppConstants.orderStatusPlaced && 
            currentStatus != AppConstants.orderStatusAssigned) {
          throw Exception('Order is in invalid state for acceptance: $currentStatus');
        }

        // Update Order
        transaction.update(orderRef, {
          'riderId': riderId,
          'status': 'accepted', // Adding 'accepted' status as per Part 3
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Update Rider availability
        transaction.update(riderRef, {
          'isAvailable': false,
          'currentOrderId': orderId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      
      _logger.i('Order $orderId successfully accepted by $riderId');
    } catch (e) {
      _logger.e('Failed to accept order: $e');
      rethrow;
    }
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      _logger.i('Updating order $orderId status to: $status');
      
      final orderRef = _firebaseFirestore.collection(AppConstants.ordersCollection).doc(orderId);
      
      await _firebaseFirestore.runTransaction((transaction) async {
        final orderSnapshot = await transaction.get(orderRef);
        if (!orderSnapshot.exists) throw Exception('Order not found');
        
        final orderData = orderSnapshot.data() as Map<String, dynamic>;
        final currentStatus = orderData['status'];
        
        // State Machine logic (Part 3)
        if (!_isValidTransition(currentStatus, status)) {
          throw Exception('Invalid status transition from $currentStatus to $status');
        }

        transaction.update(orderRef, {
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // If completed, set rider available again
        if (status == AppConstants.orderStatusDelivered) {
          final riderId = orderData['riderId'];
          if (riderId != null) {
            final riderRef = _firebaseFirestore.collection(AppConstants.ridersCollection).doc(riderId);
            transaction.update(riderRef, {
              'isAvailable': true,
              'currentOrderId': null,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
          transaction.update(orderRef, {'completedAt': FieldValue.serverTimestamp()});
        }
      });
    } catch (e) {
      _logger.e('Failed to update order status: $e');
      rethrow;
    }
  }

  bool _isValidTransition(String current, String next) {
    const transitions = {
      'placed': ['assigned', 'accepted', 'cancelled'],
      'assigned': ['accepted', 'cancelled'],
      'accepted': ['picked_up', 'cancelled'],
      'picked_up': ['washing', 'cancelled'],
      'washing': ['out_for_delivery', 'cancelled'],
      'out_for_delivery': ['delivered', 'cancelled'],
      'delivered': [],
      'cancelled': [],
    };
    
    final allowed = transitions[current] ?? [];
    return allowed.contains(next);
  }

  Stream<DocumentSnapshot> getOrderUpdates(String orderId) {
    return _firebaseFirestore
        .collection(AppConstants.ordersCollection)
        .doc(orderId)
        .snapshots();
  }

  Future<void> updateRiderLocation({
    required String riderId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      _logger.i('Updating rider location in Firestore: $latitude, $longitude');
      await _firebaseFirestore
          .collection(AppConstants.ridersCollection)
          .doc(riderId)
          .update({
        'currentLocation': GeoPoint(latitude, longitude),
        'lastLocationUpdate': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _logger.e('Failed to update rider location: $e');
      rethrow;
    }
  }

  Future<void> updateOrderRiderLocation({
    required String orderId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      _logger.i('Updating order riderLocation in Firestore: $latitude, $longitude');
      await _firebaseFirestore
          .collection(AppConstants.ordersCollection)
          .doc(orderId)
          .update({
        'riderLocation': GeoPoint(latitude, longitude),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _logger.e('Failed to update order rider location: $e');
      rethrow;
    }
  }

  Future<void> updateRiderOnlineStatus({
    required String riderId,
    required bool isOnline,
  }) async {
    try {
      _logger.i('Updating rider online status: $isOnline');
      await _firebaseFirestore
          .collection(AppConstants.ridersCollection)
          .doc(riderId)
          .update({
        'isOnline': isOnline,
        'lastStatusUpdate': DateTime.now(),
      });
    } catch (e) {
      _logger.e('Failed to update online status: $e');
      rethrow;
    }
  }
}
