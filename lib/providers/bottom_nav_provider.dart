import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared index for the bottom navigation bar in [MainNavigationScreen].
/// Exposed as a provider (instead of local State) so sibling screens —
/// like the Dashboard's stat cards — can switch tabs programmatically,
/// e.g. tapping "Active Sites" jumps straight to the Sites tab.
final bottomNavIndexProvider = StateProvider<int>((ref) => 0);
