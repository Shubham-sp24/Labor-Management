import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/site_model.dart';
import '../../providers/core_providers.dart';
import '../../providers/expense_provider.dart';
import '../../providers/advance_provider.dart';
import '../../providers/assignment_provider.dart';
import 'add_edit_site_screen.dart';
import 'site_assigned_labors_screen.dart';

class SiteDetailScreen extends ConsumerWidget {
  final String siteId;
  const SiteDetailScreen({super.key, required this.siteId});

  Future<void> _markCompleted(BuildContext context, WidgetRef ref, SiteModel site) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark Site Completed'),
        content: Text(
            '${site.siteName} will move to Completed Site History. All records are preserved permanently.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (confirmed != true) return;

    final expenses = await ref.read(expenseRepositoryProvider).streamBySite(site.id).first;
    final totalExpense = expenses.fold<double>(0, (sum, e) => sum + e.amount);

    await ref.read(siteRepositoryProvider).markCompleted(
      site: site,
      summary: {
        'siteAddress': site.siteAddress,
        'ownerName': site.ownerName,
        'startDate': site.startDate,
        'totalExpense': totalExpense,
      },
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Site marked as completed')));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siteRepo = ref.watch(siteRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Site Details')),
      body: FutureBuilder<SiteModel?>(
        future: siteRepo.getById(siteId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const AppLoader();
          final site = snapshot.data;
          if (site == null) return const Center(child: Text('Site not found'));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(site.siteName,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  StatusChip.fromStatus(site.status),
                ],
              ),
              Text(site.siteCode, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _InfoRow(icon: Icons.person_outline, label: 'Owner', value: site.ownerName),
                      const Divider(),
                      _InfoRow(icon: Icons.phone_outlined, label: 'Contact', value: site.ownerContactNumber),
                      const Divider(),
                      _InfoRow(icon: Icons.map_outlined, label: 'Address', value: site.siteAddress),
                      const Divider(),
                      _InfoRow(icon: Icons.calendar_today_outlined, label: 'Start Date', value: Formatters.date(site.startDate)),
                      if (site.estimatedCompletionDate != null) ...[
                        const Divider(),
                        _InfoRow(
                          icon: Icons.event_available_outlined,
                          label: 'Est. Completion',
                          value: Formatters.date(site.estimatedCompletionDate!),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Expense Summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Consumer(builder: (context, ref, _) {
                final expensesAsync = ref.watch(expensesBySiteProvider(siteId));
                return expensesAsync.when(
                  loading: () => const Padding(padding: EdgeInsets.all(20), child: AppLoader()),
                  error: (e, _) => Text('Error: $e'),
                  data: (expenses) {
                    final total = expenses.fold<double>(0, (s, e) => s + e.amount);
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long_outlined, color: AppColors.primary),
                        title: Text(Formatters.currency(total)),
                        subtitle: Text('${expenses.length} expense entries'),
                      ),
                    );
                  },
                );
              }),
              const SizedBox(height: 20),
              const Text('Site Advances', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Consumer(builder: (context, ref, _) {
                final advancesAsync = ref.watch(siteAdvancesProvider(siteId));
                return advancesAsync.when(
                  loading: () => const Padding(padding: EdgeInsets.all(20), child: AppLoader()),
                  error: (e, _) => Text('Error: $e'),
                  data: (advances) {
                    if (advances.isEmpty) {
                      return const Text('No site advances recorded', style: TextStyle(color: AppColors.textSecondary));
                    }
                    return Column(
                      children: advances
                          .map((a) => Card(
                                child: ListTile(
                                  title: Text(Formatters.currency(a.amount)),
                                  subtitle: Text('${a.sitePersonName} • ${Formatters.date(a.date)}'),
                                ),
                              ))
                          .toList(),
                    );
                  },
                );
              }),
              const SizedBox(height: 20),
              const Text('Assigned Labor', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Consumer(builder: (context, ref, _) {
                final assigned = ref.watch(activeAssignmentsBySiteProvider(site.id));
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.groups_outlined, color: AppColors.primary),
                    title: Text(
                        '${assigned.length} labor${assigned.length == 1 ? '' : 's'} assigned'),
                    trailing: TextButton(
                      child: const Text('View'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SiteAssignedLaborsScreen(
                            siteId: site.id,
                            siteName: site.siteName,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),
              AppButton(
                label: 'Edit Site',
                icon: Icons.edit_outlined,
                outlined: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => AddEditSiteScreen(existingSite: site)),
                ),
              ),
              if (site.status != 'completed') ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'Mark as Completed',
                  icon: Icons.check_circle_outline,
                  onPressed: () => _markCompleted(context, ref, site),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Flexible(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
      ],
    );
  }
}
