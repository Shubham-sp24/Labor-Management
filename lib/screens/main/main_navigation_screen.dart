import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/bottom_nav_provider.dart';
import '../../core/widgets/app_drawer.dart';
import '../dashboard/dashboard_screen.dart';
import '../labor/labor_list_screen.dart';
import '../site/site_list_screen.dart';
import '../attendance/attendance_screen.dart';
import '../expense/expense_list_screen.dart';

/// Root shell after login. Bottom nav covers the 5 most-used modules;
/// less frequent ones (Advances, Payments, Reports, Completed Sites)
/// are reached via Dashboard quick actions / the drawer to keep the
/// bar from getting crowded.
///
/// Tab index is held in [bottomNavIndexProvider] rather than local
/// State so other screens (e.g. Dashboard stat cards) can switch tabs.
class MainNavigationScreen extends ConsumerWidget {
  const MainNavigationScreen({super.key});

  static const _screens = [
    DashboardScreen(),
    LaborListScreen(),
    SiteListScreen(),
    AttendanceScreen(),
    ExpenseListScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(bottomNavIndexProvider);

    return PopScope(
      // Only let the system back button close/minimize the app when
      // we're already on the Dashboard tab. From any other tab (e.g.
      // after a stat card switches to Sites/Labor/Expenses), swapping
      // the IndexedStack index doesn't push a route to pop — so
      // without this, back button had nothing to pop and exited the
      // whole app instead of just returning to Dashboard.
      canPop: index == 0,
      onPopInvoked: (didPop) {
        if (didPop) return;
        ref.read(bottomNavIndexProvider.notifier).state = 0;
      },
      child: Scaffold(
        body: IndexedStack(index: index, children: _screens),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: index,
          onTap: (i) => ref.read(bottomNavIndexProvider.notifier).state = i,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'Dashboard'),
            BottomNavigationBarItem(icon: Icon(Icons.groups_outlined), activeIcon: Icon(Icons.groups), label: 'Labor'),
            BottomNavigationBarItem(icon: Icon(Icons.location_city_outlined), activeIcon: Icon(Icons.location_city), label: 'Sites'),
            BottomNavigationBarItem(icon: Icon(Icons.fact_check_outlined), activeIcon: Icon(Icons.fact_check), label: 'Attendance'),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), activeIcon: Icon(Icons.receipt_long), label: 'Expenses'),
          ],
        ),
        drawer: const AppDrawer(),
      ),
    );
  }
}
