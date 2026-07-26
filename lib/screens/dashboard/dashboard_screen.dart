import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/app_drawer.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bottom_nav_provider.dart';
import '../../providers/core_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final userAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              height: 34,
              width: 34,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.construction, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Text(AppStrings.companyName, style: TextStyle(fontSize: 16)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Sign Out'),
                  content: const Text('Are you sure you want to sign out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await ref.read(authServiceProvider).signOut();
                // AuthGate (in main.dart) listens to auth state and will
                // automatically swap back to LoginScreen — no manual nav needed.
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(dashboardStatsProvider),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              userAsync.when(
                data: (user) {
                  // TEMPORARY DEBUG: single clean print, easy to grep for,
                  // showing exactly what profile/role the app resolved.
                  // ignore: avoid_print
                  print('>>> DASHBOARD_DEBUG uid=${user?.uid} email=${user?.email} role=${user?.role}');
                  return Text(
                    'Welcome back${user != null ? ', ${user.name.split(' ').first}' : ''}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  );
                },
                loading: () => const SizedBox(height: 22),
                error: (e, __) {
                  // ignore: avoid_print
                  print('>>> DASHBOARD_DEBUG currentUserProfileProvider ERROR: $e');
                  return const SizedBox.shrink();
                },
              ),
              const SizedBox(height: 4),
              Text(Formatters.date(DateTime.now()), style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 18),
              statsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: AppLoader(message: 'Loading dashboard...'),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text('Failed to load dashboard: $e'),
                ),
                data: (stats) => Column(
                  children: [
                    GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      // Fixed card height (mainAxisExtent) instead of an
                      // aspect ratio — aspect ratio scales with screen
                      // width, which was too short on narrower phones
                      // and caused the "bottom overflowed" warning.
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 172,
                      ),
                      children: [
                        StatCard(
                          title: 'Active Sites',
                          value: '${stats.totalActiveSites}',
                          icon: Icons.location_city,
                          color: AppColors.primary,
                          subLabel: 'Completed',
                          subValue: '${stats.totalCompletedSites}',
                          onTap: () => ref.read(bottomNavIndexProvider.notifier).state = 2,
                        ),
                        StatCard(
                          title: 'Total Labors',
                          value: '${stats.totalLabors}',
                          icon: Icons.groups,
                          color: AppColors.accent,
                          subLabel: "Today's Attendance",
                          subValue: '${stats.todaysAttendanceCount}',
                          onTap: () => ref.read(bottomNavIndexProvider.notifier).state = 1,
                        ),
                        StatCard(
                          title: 'Total Payments',
                          value: Formatters.currency(stats.totalPayments),
                          icon: Icons.payments_outlined,
                          color: AppColors.success,
                          subLabel: 'Pending',
                          subValue: Formatters.currency(stats.pendingPayments),
                          onTap: () => Navigator.of(context).pushNamed('/payments'),
                        ),
                        StatCard(
                          title: 'Total Expenses',
                          value: Formatters.currency(stats.totalExpenses),
                          icon: Icons.receipt_long_outlined,
                          color: AppColors.error,
                          onTap: () => ref.read(bottomNavIndexProvider.notifier).state = 4,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Quick Actions', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              _QuickActions(),
              const SizedBox(height: 24),
              const Text('Recent Activity', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              const _RecentActivityPlaceholder(),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.person_add_alt_1, 'Add Labor', '/labor/add'),
      (Icons.add_business, 'Add Site', '/site/add'),
      (Icons.fact_check_outlined, 'Attendance', '/attendance'),
      (Icons.currency_rupee, 'Add Expense', '/expense/add'),
      (Icons.picture_as_pdf_outlined, 'Reports', '/reports'),
    ];
    return SizedBox(
      height: 90,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final (icon, label, route) = actions[i];
          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).pushNamed(route),
            child: Container(
              width: 84,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: AppColors.primary, size: 26),
                  const SizedBox(height: 8),
                  Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The full activity-feed implementation reads from the `Activities`
/// collection (written to by repositories on create/update/delete).
/// Wire it up the same way as other stream providers once you want a
/// live feed; left as a static placeholder here to keep this file focused.
class _RecentActivityPlaceholder extends StatelessWidget {
  const _RecentActivityPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const EmptyStateView(
      icon: Icons.history,
      title: 'No recent activity yet',
      subtitle: 'Actions like adding labor, marking attendance, and logging\nexpenses will show up here.',
    );
  }
}