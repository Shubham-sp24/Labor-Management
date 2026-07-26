import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/supervisor_model.dart';
import 'core_providers.dart';

const _kSupervisorMobileKey = 'supervisor_session_mobile';

/// Mirrors [firebaseAuthStateProvider] but for PIN-based supervisors,
/// who never get a Firebase [User]/request.auth. AuthGate in main.dart
/// checks this alongside the Firebase stream to decide what to show.
///
/// Persists only the mobile number to disk; the full [SupervisorModel]
/// (name, assigned site, active flag) is re-fetched from Firestore on
/// load so a deactivated or reassigned supervisor doesn't stay signed
/// in on stale local data.
class SupervisorSessionNotifier extends StateNotifier<AsyncValue<SupervisorModel?>> {
  final Ref _ref;
  SupervisorSessionNotifier(this._ref) : super(const AsyncValue.loading()) {
    _restore();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final mobile = prefs.getString(_kSupervisorMobileKey);
    if (mobile == null) {
      state = const AsyncValue.data(null);
      return;
    }
    try {
      final supervisor = await _ref.read(supervisorRepositoryProvider).getByMobile(mobile);
      // If the account was deactivated or removed since last login,
      // don't silently keep them signed in.
      if (supervisor == null || !supervisor.active) {
        await prefs.remove(_kSupervisorMobileKey);
        state = const AsyncValue.data(null);
      } else {
        state = AsyncValue.data(supervisor);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signIn(SupervisorModel supervisor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSupervisorMobileKey, supervisor.mobileNumber);
    state = AsyncValue.data(supervisor);
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSupervisorMobileKey);
    state = const AsyncValue.data(null);
  }
}

final supervisorSessionProvider =
    StateNotifierProvider<SupervisorSessionNotifier, AsyncValue<SupervisorModel?>>(
  (ref) => SupervisorSessionNotifier(ref),
);

/// Convenience bool, mirrors isLoggedInProvider's shape for the
/// Firebase side.
final isSupervisorLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(supervisorSessionProvider).maybeWhen(
        data: (s) => s != null,
        orElse: () => false,
      );
});
