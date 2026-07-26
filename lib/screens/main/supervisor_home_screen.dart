import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/attendance_model.dart';
import '../../models/expense_model.dart';
import '../../models/supervisor_model.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/expense_provider.dart';
import '../../providers/supervisor_session_provider.dart';
import '../expense/expense_list_screen.dart';

/// Home shell for a PIN-based supervisor session. Deliberately
/// separate from MainNavigationScreen: that shell's other tabs (full
/// Labor/Sites lists, editing) call repository methods that require
/// isAdmin()/isSupervisor() under normal Firebase Auth, which a
/// PIN-supervisor doesn't have — so this shell only exposes the three
/// things Firestore rules actually let them do, all scoped to their
/// one assigned site: view their labor list, mark attendance, and
/// view/add expenses.
class SupervisorHomeScreen extends ConsumerStatefulWidget {
  final SupervisorModel supervisor;
  const SupervisorHomeScreen({super.key, required this.supervisor});

  @override
  ConsumerState<SupervisorHomeScreen> createState() => _SupervisorHomeScreenState();
}

class _SupervisorHomeScreenState extends ConsumerState<SupervisorHomeScreen> {
  int _tabIndex = 0;

  static const _titles = ['Assigned Labor', 'Attendance', 'Expenses'];

  @override
  Widget build(BuildContext context) {
    final supervisor = widget.supervisor;

    return PopScope(
      canPop: _tabIndex == 0,
      onPopInvoked: (didPop) {
        if (didPop) return;
        setState(() => _tabIndex = 0);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('${_titles[_tabIndex]} · ${supervisor.assignedSiteName}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sign Out',
              onPressed: () => ref.read(supervisorSessionProvider.notifier).signOut(),
            ),
          ],
        ),
        body: IndexedStack(
          index: _tabIndex,
          children: [
            _SupervisorLaborListTab(supervisor: supervisor),
            _SupervisorAttendanceBody(supervisor: supervisor),
            _SupervisorExpensesTab(supervisor: supervisor),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _tabIndex,
          onTap: (i) => setState(() => _tabIndex = i),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.groups_outlined), activeIcon: Icon(Icons.groups), label: 'Labor'),
            BottomNavigationBarItem(
                icon: Icon(Icons.fact_check_outlined), activeIcon: Icon(Icons.fact_check), label: 'Attendance'),
            BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined), activeIcon: Icon(Icons.receipt_long), label: 'Expenses'),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Tab 1: Assigned Labor list (read-only — editing labors stays admin-only)
// ---------------------------------------------------------------------

class _SupervisorLaborListTab extends ConsumerWidget {
  final SupervisorModel supervisor;
  const _SupervisorLaborListTab({required this.supervisor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StreamBuilder(
      stream: ref.read(assignmentRepositoryProvider).streamBySite(supervisor.assignedSiteId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const AppLoader();
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));

        final assignments = (snapshot.data ?? []).where((a) => a.status == 'active').toList();
        if (assignments.isEmpty) {
          return const EmptyStateView(
            icon: Icons.groups_outlined,
            title: 'No labors assigned',
            subtitle: 'Ask your admin to assign labors to this site.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: assignments.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final a = assignments[i];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withOpacity(0.12),
                  child: Text(a.laborName.isNotEmpty ? a.laborName[0].toUpperCase() : '?'),
                ),
                title: Text(a.laborName, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${a.role} · Since ${Formatters.date(a.assignedDate)}'),
                trailing: Text(Formatters.currency(a.dailyWage),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            );
          },
        );
      },
    );
  }
}

// ---------------------------------------------------------------------
// Tab 2: Attendance (same behavior as before, just moved into a tab)
// ---------------------------------------------------------------------

const _editWindow = Duration(hours: 24);

class _SupervisorAttendanceBody extends ConsumerStatefulWidget {
  final SupervisorModel supervisor;
  const _SupervisorAttendanceBody({required this.supervisor});

  @override
  ConsumerState<_SupervisorAttendanceBody> createState() => _SupervisorAttendanceBodyState();
}

class _SupervisorAttendanceBodyState extends ConsumerState<_SupervisorAttendanceBody> {
  final Map<String, String> _pendingStatus = {};

  bool _isLocked(AttendanceModel? existing) {
    if (existing == null) return false;
    return DateTime.now().isAfter(existing.createdAt.add(_editWindow));
  }

  Future<void> _mark(String laborId, String laborName, String status, AttendanceModel? existing) async {
    if (_isLocked(existing)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This record is locked — the 24-hour edit window has passed.')),
      );
      return;
    }
    final date = ref.read(attendanceSelectedDateProvider);
    setState(() => _pendingStatus[laborId] = status);
    final record = AttendanceModel(
      id: '',
      date: date,
      siteId: widget.supervisor.assignedSiteId,
      siteName: widget.supervisor.assignedSiteName,
      laborId: laborId,
      laborName: laborName,
      status: status,
      overtimeHours: existing?.overtimeHours ?? 0,
      remarks: existing?.remarks ?? '',
      createdAt: existing?.createdAt ?? DateTime.now(),
      markedByMobile: widget.supervisor.mobileNumber,
    );
    try {
      await ref.read(attendanceRepositoryProvider).markAttendance(record);
    } catch (e) {
      if (mounted) {
        setState(() => _pendingStatus.remove(laborId));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(attendanceSelectedDateProvider);
    final attendanceAsync = ref.watch(
      attendanceForSiteDateProvider((siteId: widget.supervisor.assignedSiteId, date: selectedDate)),
    );

    return Column(
      children: [
        Container(
          color: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Colors.white),
                onPressed: () => ref.read(attendanceSelectedDateProvider.notifier).state =
                    selectedDate.subtract(const Duration(days: 1)),
              ),
              Expanded(
                child: Center(
                  child: TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2015),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        ref.read(attendanceSelectedDateProvider.notifier).state = picked;
                      }
                    },
                    child: Text(
                      Formatters.relativeDay(selectedDate),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: Colors.white),
                onPressed: selectedDate.isBefore(DateTime.now())
                    ? () => ref.read(attendanceSelectedDateProvider.notifier).state =
                        selectedDate.add(const Duration(days: 1))
                    : null,
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: ref
                .read(assignmentRepositoryProvider)
                .streamBySite(widget.supervisor.assignedSiteId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const AppLoader();
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final assignments =
                  (snapshot.data ?? []).where((a) => a.status == 'active').toList();
              if (assignments.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.groups_outlined,
                  title: 'No labors assigned',
                  subtitle: 'Ask your admin to assign labors to this site.',
                );
              }
              final marked = attendanceAsync.value ?? [];
              final markedMap = {for (final a in marked) a.laborId: a};

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: assignments.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final assignment = assignments[i];
                  final existing = markedMap[assignment.laborId];
                  final currentStatus = _pendingStatus[assignment.laborId] ?? existing?.status;
                  final locked = _isLocked(existing);

                  return Card(
                    child: ListTile(
                      title: Text(assignment.laborName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(assignment.role, style: const TextStyle(fontSize: 12)),
                      trailing: Opacity(
                        opacity: locked ? 0.4 : 1,
                        child: IgnorePointer(
                          ignoring: locked,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _StatusPill(
                                label: 'P',
                                selected: currentStatus == 'present',
                                color: AppColors.success,
                                onTap: () =>
                                    _mark(assignment.laborId, assignment.laborName, 'present', existing),
                              ),
                              const SizedBox(width: 6),
                              _StatusPill(
                                label: 'H',
                                selected: currentStatus == 'halfDay',
                                color: AppColors.warning,
                                onTap: () =>
                                    _mark(assignment.laborId, assignment.laborName, 'halfDay', existing),
                              ),
                              const SizedBox(width: 6),
                              _StatusPill(
                                label: 'A',
                                selected: currentStatus == 'absent',
                                color: AppColors.error,
                                onTap: () =>
                                    _mark(assignment.laborId, assignment.laborName, 'absent', existing),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _StatusPill({required this.label, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 32,
        width: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : color.withOpacity(0.08),
          shape: BoxShape.circle,
          border: Border.all(color: color, width: selected ? 0 : 1),
        ),
        child: Text(
          label,
          style: TextStyle(color: selected ? Colors.white : color, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Tab 3: Expenses — view this site's expenses + add new ones
// ---------------------------------------------------------------------

class _SupervisorExpensesTab extends ConsumerWidget {
  final SupervisorModel supervisor;
  const _SupervisorExpensesTab({required this.supervisor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(expensesBySiteProvider(supervisor.assignedSiteId));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AddExpenseScreen(supervisor: supervisor)),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: expensesAsync.when(
        loading: () => const AppLoader(),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (expenses) {
          if (expenses.isEmpty) {
            return const EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title: 'No expenses recorded',
              subtitle: 'Log this site\'s expenses to track spending.',
            );
          }
          final total = expenses.fold<double>(0, (s, e) => s + e.amount);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(color: AppColors.textSecondary)),
                    Text(Formatters.currency(total),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  itemCount: expenses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _ExpenseTile(expense: expenses[i]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  final ExpenseModel expense;
  const _ExpenseTile({required this.expense});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.accent.withOpacity(0.15),
          child: Text(expense.category.isNotEmpty ? expense.category[0] : '?',
              style: const TextStyle(color: AppColors.accent)),
        ),
        title: Text(expense.category),
        subtitle: Text('${expense.description}\n${Formatters.date(expense.date)} · Paid by ${expense.paidBy}'),
        isThreeLine: true,
        trailing: Text(Formatters.currency(expense.amount), style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
