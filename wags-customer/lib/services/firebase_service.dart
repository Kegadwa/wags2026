import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:logger/logger.dart';
import 'package:wags_customer/core/constants.dart';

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
      _logger.i('Starting Google Sign-In');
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
        // Map Google profile to UserModel fields
        final String displayName = user.displayName ?? 'User';
        final List<String> nameParts = displayName.split(' ');
        final String firstName = nameParts.length > 1 ? nameParts.first : displayName;
        final String lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

        await saveUserData(
          userId: user.uid,
          userData: {
            'email': user.email,
            'firstName': firstName,
            'lastName': lastName,
            'profileImageUrl': user.photoURL,
            'phoneNumber': user.phoneNumber,
            'updatedAt': FieldValue.serverTimestamp(),
            'role': 'customer', // Default role for customer app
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
      _logger.i('Signing up with email: $email');
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = userCredential.user;
      if (user != null) {
        await saveUserData(
          userId: user.uid,
          userData: {
            'email': email,
            'firstName': firstName,
            'lastName': lastName,
            'phoneNumber': phoneNumber,
            'role': 'customer',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      }
      return userCredential;
    } on FirebaseAuthException catch (e) {
      _logger.e('Sign up failed: ${e.message}');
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
  Future<void> saveUserData({
    required String userId,
    required Map<String, dynamic> userData,
  }) async {
    try {
      _logger.i('Saving user data for: $userId');
      await _firebaseFirestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .set(userData, SetOptions(merge: true));
    } catch (e) {
      _logger.e('Failed to save user data: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      _logger.i('Fetching user data for: $userId');
      final doc = await _firebaseFirestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();
      return doc.data();
    } catch (e) {
      _logger.e('Failed to fetch user data: $e');
      rethrow;
    }
  }

  Stream<QuerySnapshot> getLaundromats({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) {
    _logger.i('Loading laundromats near: $latitude, $longitude');
    return _firebaseFirestore
        .collection(AppConstants.laundromatsCollection)
        .where('isActive', isEqualTo: true)
        .snapshots();
  }

  Future<void> createOrder({
    required String orderId,
    required Map<String, dynamic> orderData,
  }) async {
    try {
      _logger.i('Creating order: $orderId');
      final orderRef = _firebaseFirestore.collection(AppConstants.ordersCollection).doc(orderId);
      
      await orderRef.set({
        ...orderData,
        'status': AppConstants.orderStatusPlaced,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 🧪 DEVELOPER MOCK: Automatic Assignment (Since Cloud Functions are not deployed)
      // In production, the Cloud Function 'onOrderCreated' handles this.
      _simulateCloudFunctionAssignment(orderId);
      
    } catch (e) {
      _logger.e('Failed to create order: $e');
      rethrow;
    }
  }

  /// Temporary simulation of the server-side assignment logic
  Future<void> _simulateCloudFunctionAssignment(String orderId) async {
    try {
      _logger.i('DEV_MOCK: Searching for available riders...');
      final availableRiders = await _firebaseFirestore
          .collection(AppConstants.ridersCollection)
          .where('isOnline', isEqualTo: true)
          .where('isAvailable', isEqualTo: true)
          .limit(1)
          .get();

      if (availableRiders.docs.isNotEmpty) {
        final rider = availableRiders.docs.first;
        final riderId = rider.id;
        
        _logger.i('DEV_MOCK: Assigning rider $riderId to $orderId');
        
        final batch = _firebaseFirestore.batch();
        batch.update(_firebaseFirestore.collection(AppConstants.ordersCollection).doc(orderId), {
          'riderId': riderId,
          'status': AppConstants.orderStatusAssigned,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        
        batch.update(rider.reference, {
          'isAvailable': false,
          'currentOrderId': orderId,
        });
        
        await batch.commit();
        _logger.i('DEV_MOCK: Assignment successful');
      } else {
        _logger.w('DEV_MOCK: No riders online/available yet.');
      }
    } catch (e) {
      _logger.e('DEV_MOCK: Assignment failed: $e');
    }
  }

  Stream<QuerySnapshot> getCustomerOrders(String customerId) {
    _logger.i('Loading orders for customer: $customerId');
    return _firebaseFirestore
        .collection(AppConstants.ordersCollection)
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<DocumentSnapshot> getOrderUpdates(String orderId) {
    return _firebaseFirestore
        .collection(AppConstants.ordersCollection)
        .doc(orderId)
        .snapshots();
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      _logger.i('Updating order $orderId status to: $status');
      await _firebaseFirestore
          .collection(AppConstants.ordersCollection)
          .doc(orderId)
          .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
    } catch (e) {
      _logger.e('Failed to update order status: $e');
      rethrow;
    }
  }

  Stream<QuerySnapshot> getServices(String laundromatId) {
    return _firebaseFirestore
        .collection(AppConstants.servicesCollection)
        .where('laundromatId', isEqualTo: laundromatId)
        .snapshots();
  }
}
