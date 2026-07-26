import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/supervisor_model.dart';
import '../../providers/supervisor_provider.dart';
import 'add_edit_supervisor_screen.dart';

/// Admin-only screen (see AppDrawer, which hides this item for
/// non-admins) for creating and managing PIN-login supervisors.
class UserManagementScreen extends ConsumerWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final supervisorsAsync = ref.watch(allSupervisorsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('User Management')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AddEditSupervisorScreen()),
        ),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Supervisor'),
      ),
      body: supervisorsAsync.when(
        loading: () => const AppLoader(),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (supervisors) {
          if (supervisors.isEmpty) {
            return const EmptyStateView(
              icon: Icons.supervisor_account_outlined,
              title: 'No supervisors yet',
              subtitle: 'Add a supervisor and assign them a site — they log in with\n'
                  'their mobile number and PIN, no password needed.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: supervisors.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) => _SupervisorTile(supervisor: supervisors[i]),
          );
        },
      ),
    );
  }
}

class _SupervisorTile extends StatelessWidget {
  final SupervisorModel supervisor;
  const _SupervisorTile({required this.supervisor});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AddEditSupervisorScreen(existingSupervisor: supervisor)),
        ),
        leading: CircleAvatar(
          backgroundColor: supervisor.active
              ? AppColors.primary.withOpacity(0.12)
              : AppColors.disabled.withOpacity(0.2),
          child: Text(supervisor.name.isNotEmpty ? supervisor.name[0].toUpperCase() : '?'),
        ),
        title: Text(supervisor.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${supervisor.mobileNumber} · ${supervisor.assignedSiteName}'),
        trailing: !supervisor.active
            ? const Chip(
                label: Text('Inactive', style: TextStyle(fontSize: 11)),
                visualDensity: VisualDensity.compact,
                backgroundColor: Color(0xFFEEEEEE),
              )
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}
