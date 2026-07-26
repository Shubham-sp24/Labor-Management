import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'labor_provider.dart';
import 'site_provider.dart';
import 'expense_provider.dart';
import 'payment_provider.dart';
import 'advance_provider.dart';
import 'attendance_provider.dart';

class DashboardStats {
  final int totalActiveSites;
  final int totalCompletedSites;
  final int totalLabors;
  final int todaysAttendanceCount;
  final double totalPayments;
  final double totalExpenses;
  final double pendingPayments; // sum of unsettled labor advances, as a proxy for dues

  const DashboardStats({
    this.totalActiveSites = 0,
    this.totalCompletedSites = 0,
    this.totalLabors = 0,
    this.todaysAttendanceCount = 0,
    this.totalPayments = 0,
    this.totalExpenses = 0,
    this.pendingPayments = 0,
  });
}

/// Combines several independent streams into one dashboard snapshot.
/// Each `.whenData` / `.value` access degrades gracefully to 0 while
/// that particular stream is still loading, so the dashboard renders
/// incrementally instead of blocking on the slowest collection.
final dashboardStatsProvider = Provider<AsyncValue<DashboardStats>>((ref) {
  final activeSites = ref.watch(activeSitesProvider);
  final completedSites = ref.watch(completedSitesProvider);
  final labors = ref.watch(allLaborsProvider);
  final today = ref.watch(attendanceForDateProvider(DateTime.now()));
  final payments = ref.watch(allPaymentsProvider);
  final expenses = ref.watch(allExpensesProvider);
  final advances = ref.watch(allLaborAdvancesProvider);

  // If everything critical is still loading, show loading state.
  if (labors.isLoading && activeSites.isLoading) {
    return const AsyncValue.loading();
  }

  final stats = DashboardStats(
    totalActiveSites: activeSites.value?.length ?? 0,
    totalCompletedSites: completedSites.value?.length ?? 0,
    totalLabors: labors.value?.length ?? 0,
    todaysAttendanceCount:
        today.value?.where((a) => a.status != 'absent').length ?? 0,
    totalPayments: payments.value?.fold<double>(0, (sum, p) => sum + p.netAmount) ?? 0,
    totalExpenses: expenses.value?.fold<double>(0, (sum, e) => sum + e.amount) ?? 0,
    pendingPayments:
        advances.value?.where((a) => !a.settled).fold<double>(0, (sum, a) => sum + a.amount) ?? 0,
  );

  return AsyncValue.data(stats);
});
