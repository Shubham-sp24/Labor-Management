import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import '../../providers/core_providers.dart';
import '../../providers/auth_provider.dart';
import '../../screens/user_management/user_management_screen.dart';

/// Shared side-drawer menu (Assignments, Advances, Payments, Completed
/// Site History, Reports, Sign Out).
///
/// IMPORTANT: this must be attached to `Scaffold(drawer: ...)` on
/// *every* individual tab screen (Dashboard, Labor, Sites, Attendance,
/// Expenses) — not just the outer MainNavigationScreen. Each tab
/// screen builds its own Scaffold/AppBar (so the IndexedStack can
/// swap between them), and Flutter's automatic hamburger icon only
/// appears when the *nearest* Scaffold ancestor has a drawer set. A
/// drawer set only on the outer Scaffold is invisible/unreachable
/// from inside those nested Scaffolds.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userProfileAsync = ref.watch(currentUserProfileProvider);
    final isAdmin = userProfileAsync.maybeWhen(data: (u) => u?.isAdmin ?? false, orElse: () => false);

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: AppColors.primary),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(AppStrings.companyName,
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          if (isAdmin)
            ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('User Management'),
              onTap: () {
                Navigator.of(context).pop(); // close drawer first
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UserManagementScreen()),
                );
              },
            ),
          ListTile(
            leading: const Icon(Icons.assignment_ind_outlined),
            title: const Text('Assignments'),
            onTap: () => Navigator.of(context).pushNamed('/assignments'),
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: const Text('Advances'),
            onTap: () => Navigator.of(context).pushNamed('/advances'),
          ),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Payments'),
            onTap: () => Navigator.of(context).pushNamed('/payments'),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Completed Site History'),
            onTap: () => Navigator.of(context).pushNamed('/completed-sites'),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('Reports'),
            onTap: () => Navigator.of(context).pushNamed('/reports'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign Out'),
            onTap: () async {
              Navigator.of(context).pop(); // close drawer
              await ref.read(authServiceProvider).signOut();
              // AuthGate (in main.dart) listens to auth state and will
              // automatically swap back to LoginScreen — no manual nav needed.
            },
          ),
        ],
      ),
    );
  }
}
