import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../providers/core_providers.dart';
import '../../providers/advance_provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/assignment_provider.dart';
import '../../models/labor_model.dart';
import 'add_edit_labor_screen.dart';
import '../assignment/assignment_screen.dart';

class LaborDetailScreen extends ConsumerWidget {
  final String laborId;
  const LaborDetailScreen({super.key, required this.laborId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final laborRepo = ref.watch(laborRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Labor Details')),
      body: FutureBuilder<LaborModel?>(
        future: laborRepo.getById(laborId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const AppLoader();
          final labor = snapshot.data;
          if (labor == null) return const Center(child: Text('Labor not found'));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.primary.withOpacity(0.12),
                  backgroundImage: labor.photoUrl.isNotEmpty ? NetworkImage(labor.photoUrl) : null,
                  child: labor.photoUrl.isEmpty
                      ? Text(labor.name.isNotEmpty ? labor.name[0].toUpperCase() : '?',
                          style: const TextStyle(fontSize: 28, color: AppColors.primary))
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(labor.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              Center(child: Text(labor.role, style: const TextStyle(color: AppColors.textSecondary))),
              const SizedBox(height: 8),
              Center(child: StatusChip.fromStatus(labor.status)),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _InfoRow(icon: Icons.phone_outlined, label: 'Mobile', value: labor.mobileNumber),
                      const Divider(),
                      _InfoRow(icon: Icons.home_outlined, label: 'Address', value: labor.address),
                      const Divider(),
                      _InfoRow(
                          icon: Icons.currency_rupee, label: 'Daily Wage', value: Formatters.currency(labor.dailyWage)),
                      const Divider(),
                      _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Joining Date',
                          value: Formatters.date(labor.joiningDate)),
                      const Divider(),
                      _InfoRow(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Advance Balance',
                          value: Formatters.currency(labor.advanceDeduction0)),
                      const Divider(),
                      Consumer(builder: (context, ref, _) {
                        final current = ref.watch(currentSiteForLaborProvider(labor.id));
                        return _InfoRow(
                          icon: Icons.location_city_outlined,
                          label: 'Current Site',
                          value: current?.siteName ?? 'Not assigned',
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Manage Site Assignment',
                icon: Icons.assignment_ind_outlined,
                outlined: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AssignmentScreen()),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Advance History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Consumer(builder: (context, ref, _) {
                final advancesAsync = ref.watch(laborAdvancesProvider(laborId));
                return advancesAsync.when(
                  loading: () => const Padding(padding: EdgeInsets.all(20), child: AppLoader()),
                  error: (e, _) => Text('Error: $e'),
                  data: (advances) {
                    if (advances.isEmpty) {
                      return const Text('No advances recorded', style: TextStyle(color: AppColors.textSecondary));
                    }
                    return Column(
                      children: advances
                          .map((a) => Card(
                                child: ListTile(
                                  title: Text(Formatters.currency(a.amount)),
                                  subtitle: Text('${a.reason} • ${Formatters.date(a.date)}'),
                                  trailing: StatusChip(
                                    label: a.settled ? 'Settled' : 'Pending',
                                    color: a.settled ? AppColors.success : AppColors.warning,
                                  ),
                                ),
                              ))
                          .toList(),
                    );
                  },
                );
              }),
              const SizedBox(height: 20),
              const Text('Payment History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Consumer(builder: (context, ref, _) {
                final paymentsAsync = ref.watch(paymentsByLaborProvider(laborId));
                return paymentsAsync.when(
                  loading: () => const Padding(padding: EdgeInsets.all(20), child: AppLoader()),
                  error: (e, _) => Text('Error: $e'),
                  data: (payments) {
                    if (payments.isEmpty) {
                      return const Text('No payments recorded', style: TextStyle(color: AppColors.textSecondary));
                    }
                    return Column(
                      children: payments
                          .map((p) => Card(
                                child: ListTile(
                                  title: Text(Formatters.currency(p.netAmount)),
                                  subtitle: Text('${p.paymentMode} • ${Formatters.date(p.paidDate)}'),
                                  trailing: Text('${p.attendanceDays} days'),
                                ),
                              ))
                          .toList(),
                    );
                  },
                );
              }),
              const SizedBox(height: 24),
              AppButton(
                label: 'Edit Labor',
                icon: Icons.edit_outlined,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => AddEditLaborScreen(existingLabor: labor)),
                ),
              ),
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
        Flexible(
          child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
