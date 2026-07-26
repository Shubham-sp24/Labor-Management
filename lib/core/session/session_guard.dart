import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/core_providers.dart';
import '../../providers/supervisor_session_provider.dart';

/// How long the app can sit backgrounded before the next resume forces
/// a sign-out. Kept as a top-level const so it's easy to find and tune.
const sessionTimeout = Duration(hours: 1);

const _kLastPausedAtKey = 'session_last_paused_at_ms';

/// Wraps the whole app (placed above [AuthGate] in main.dart) and
/// watches the app lifecycle. Records a timestamp whenever the app is
/// backgrounded; if it's reopened more than [sessionTimeout] later —
/// including after the OS has killed the process entirely while
/// minimized, since the timestamp is persisted to disk rather than
/// held in memory — the user is signed out before they see anything.
///
/// [AuthGate] already listens to the Firebase auth-state stream, so
/// calling signOut() here is enough to bounce the user back to
/// LoginScreen automatically; no manual navigation needed.
class SessionGuard extends ConsumerStatefulWidget {
  final Widget child;
  const SessionGuard({super.key, required this.child});

  @override
  ConsumerState<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends ConsumerState<SessionGuard> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Cold start (or relaunch after the OS killed the app while
    // backgrounded) — check right away rather than waiting for a
    // lifecycle callback that may not fire on first launch.
    _checkSessionExpiry();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _recordPausedNow();
    } else if (state == AppLifecycleState.resumed) {
      _checkSessionExpiry();
    }
  }

  Future<void> _recordPausedNow() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastPausedAtKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> _checkSessionExpiry() async {
    final prefs = await SharedPreferences.getInstance();
    final lastPausedMs = prefs.getInt(_kLastPausedAtKey);
    if (lastPausedMs == null) return; // app has never been backgrounded yet — nothing to check

    final lastPaused = DateTime.fromMillisecondsSinceEpoch(lastPausedMs);
    final elapsed = DateTime.now().difference(lastPaused);

    if (elapsed >= sessionTimeout) {
      await prefs.remove(_kLastPausedAtKey);
      // Only one of these will actually have an active session, but
      // it's cheap and safe to clear both rather than branch on which
      // provider is currently populated.
      await ref.read(authServiceProvider).signOut();
      await ref.read(supervisorSessionProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
