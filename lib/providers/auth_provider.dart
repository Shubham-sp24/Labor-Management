import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user_model.dart';
import 'core_providers.dart';

/// Raw Firebase auth stream — fires on sign-in / sign-out / token refresh.
final firebaseAuthStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

/// Resolves the signed-in Firebase user into our own AppUserModel
/// (with role + permissions) by reading the Users/{uid} document.
final currentUserProfileProvider = FutureProvider<AppUserModel?>((ref) async {
  final authState = ref.watch(firebaseAuthStateProvider);
  return authState.when(
    data: (user) async {
      if (user == null) return null;
      return ref.watch(authServiceProvider).fetchUserProfile(user.uid);
    },
    loading: () async => null,
    error: (_, __) async => null,
  );
});

/// Convenience bool for gating routes/UI while auth is resolving.
final isLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(firebaseAuthStateProvider).maybeWhen(
        data: (user) => user != null,
        orElse: () => false,
      );
});
