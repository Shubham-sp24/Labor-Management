import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/app_drawer.dart';
import '../../models/attendance_model.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/labor_provider.dart';
import '../../providers/core_providers.dart';

/// Matches the Firestore rule: edits are only accepted within this window
/// of the record's original `createdAt`. Keep these in sync — the rule is
/// the real enforcement, this is just so the UI doesn't invite a tap that
/// Firestore will reject anyway.
const _editWindow = Duration(hours: 24);

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  // Local optimistic state so tapping a status pill feels instant while
  // the write goes to Firestore in the background.
  final Map<String, String> _pendingStatus = {};

  bool _isLocked(AttendanceModel? existing) {
    if (existing == null) return false; // marking for the first time is always allowed
    return DateTime.now().isAfter(existing.createdAt.add(_editWindow));
  }

  void _showLockedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This attendance record is locked — the 24-hour edit window has passed.'),
      ),
    );
  }

  Future<void> _mark(
    String laborId,
    String laborName,
    String status,
    AttendanceModel? existing,
  ) async {
    if (_isLocked(existing)) {
      _showLockedMessage();
      return;
    }
    final date = ref.read(attendanceSelectedDateProvider);
    setState(() => _pendingStatus[laborId] = status);
    final record = AttendanceModel(
      id: '',
      date: date,
      siteId: existing?.siteId ?? 'unassigned', // Replace with actual site once Labor Assignment module drives this
      siteName: existing?.siteName ?? '-',
      laborId: laborId,
      laborName: laborName,
      status: status,
      overtimeHours: existing?.overtimeHours ?? 0,
      remarks: existing?.remarks ?? '',
      // Preserve the original createdAt on edits — resetting it here would
      // silently reopen the 24-hour edit window every time someone re-marks.
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    await ref.read(attendanceRepositoryProvider).markAttendance(record);
  }

  Future<void> _showOvertimeDialog(AttendanceModel? existing, String laborId, String laborName) async {
    if (existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mark attendance (Present/Half-day) before adding overtime.')),
      );
      return;
    }
    if (_isLocked(existing)) {
      _showLockedMessage();
      return;
    }

    final controller = TextEditingController(
      text: existing.overtimeHours == 0 ? '' : existing.overtimeHours.toString(),
    );

    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Overtime — ${existing.laborName}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Overtime hours',
            hintText: 'e.g. 2.5',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(controller.text.trim()) ?? 0;
              Navigator.of(context).pop(value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == null) return;

    final date = ref.read(attendanceSelectedDateProvider);
    final record = AttendanceModel(
      id: '',
      date: date,
      siteId: existing.siteId,
      siteName: existing.siteName,
      laborId: laborId,
      laborName: laborName,
      status: existing.status,
      overtimeHours: result,
      remarks: existing.remarks,
      createdAt: existing.createdAt,
    );
    await ref.read(attendanceRepositoryProvider).markAttendance(record);
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(attendanceSelectedDateProvider);
    final laborsAsync = ref.watch(activeLaborsProvider);
    final attendanceAsync = ref.watch(attendanceForDateProvider(selectedDate));

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Attendance')),
      body: Column(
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
            child: laborsAsync.when(
              loading: () => const AppLoader(),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (labors) {
                if (labors.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.groups_outlined,
                    title: 'No active labors',
                    subtitle: 'Add active labors first to mark attendance.',
                  );
                }
                final marked = attendanceAsync.value ?? [];
                final markedMap = {for (final a in marked) a.laborId: a};

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: labors.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final labor = labors[i];
                    final existing = markedMap[labor.id];
                    final currentStatus = _pendingStatus[labor.id] ?? existing?.status;
                    final locked = _isLocked(existing);
                    final showOvertime = currentStatus == 'present' || currentStatus == 'halfDay';

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.primary.withOpacity(0.12),
                                  backgroundImage: labor.photoUrl.isNotEmpty ? NetworkImage(labor.photoUrl) : null,
                                  child: labor.photoUrl.isEmpty
                                      ? Text(labor.name.isNotEmpty ? labor.name[0].toUpperCase() : '?')
                                      : null,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(labor.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                          if (locked) ...[
                                            const SizedBox(width: 6),
                                            const Icon(Icons.lock_outline, size: 14, color: AppColors.textSecondary),
                                          ],
                                        ],
                                      ),
                                      Text(labor.role, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    ],
                                  ),
                                ),
                                Opacity(
                                  opacity: locked ? 0.4 : 1,
                                  child: IgnorePointer(
                                    ignoring: locked,
                                    child: Row(
                                      children: [
                                        _StatusPill(
                                          label: 'P',
                                          selected: currentStatus == 'present',
                                          color: AppColors.success,
                                          onTap: () => _mark(labor.id, labor.name, 'present', existing),
                                        ),
                                        const SizedBox(width: 6),
                                        _StatusPill(
                                          label: 'H',
                                          selected: currentStatus == 'halfDay',
                                          color: AppColors.warning,
                                          onTap: () => _mark(labor.id, labor.name, 'halfDay', existing),
                                        ),
                                        const SizedBox(width: 6),
                                        _StatusPill(
                                          label: 'A',
                                          selected: currentStatus == 'absent',
                                          color: AppColors.error,
                                          onTap: () => _mark(labor.id, labor.name, 'absent', existing),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (showOvertime) ...[
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: locked
                                      ? _showLockedMessage
                                      : () => _showOvertimeDialog(existing, labor.id, labor.name),
                                  icon: const Icon(Icons.access_time, size: 16),
                                  label: Text(
                                    (existing?.overtimeHours ?? 0) > 0
                                        ? 'OT: ${existing!.overtimeHours} hrs'
                                        : 'Add overtime',
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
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
        height: 34,
        width: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : color.withOpacity(0.08),
          shape: BoxShape.circle,
          border: Border.all(color: color, width: selected ? 0 : 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : color,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}