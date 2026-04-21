import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wags_rider/services/firebase_service.dart';
import 'package:wags_rider/services/providers.dart';

// Auth State Notifier for Riders
class RiderAuthNotifier extends StateNotifier<AsyncValue<User?>> {
  final FirebaseService _firebaseService;

  RiderAuthNotifier(this._firebaseService) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _firebaseService.authStateChanges.listen(
      (user) {
        state = AsyncValue.data(user);
      },
      onError: (error, stackTrace) {
        state = AsyncValue.error(error, stackTrace);
      },
    );
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phoneNumber,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _firebaseService.signUpWithEmail(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        phoneNumber: phoneNumber,
      );
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _firebaseService.signInWithEmail(
        email: email,
        password: password,
      );
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      await _firebaseService.signInWithGoogle();
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _firebaseService.signOut();
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }
}

// Auth Provider for Rider
final riderAuthProvider = StateNotifierProvider<RiderAuthNotifier, AsyncValue<User?>>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return RiderAuthNotifier(firebaseService);
});

// Is Authenticated Provider
final isRiderAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(riderAuthProvider);
  return authState.whenData((user) => user != null).value ?? false;
});
