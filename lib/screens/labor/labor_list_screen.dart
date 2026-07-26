import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/app_drawer.dart';
import '../../providers/labor_provider.dart';
import 'add_edit_labor_screen.dart';
import 'labor_detail_screen.dart';

class LaborListScreen extends ConsumerWidget {
  const LaborListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final laborsAsync = ref.watch(filteredLaborsProvider);
    final roleFilter = ref.watch(laborRoleFilterProvider);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Labor Management')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const AddEditLaborScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add Labor'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: AppSearchBar(
              hint: 'Search by name or mobile number',
              onChanged: (v) => ref.read(laborSearchQueryProvider.notifier).state = v,
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['All', ...kDefaultLaborRoles].map((role) {
                final selected = roleFilter == role;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(role),
                    selected: selected,
                    onSelected: (_) => ref.read(laborRoleFilterProvider.notifier).state = role,
                    selectedColor: AppColors.primary.withOpacity(0.15),
                    labelStyle: TextStyle(
                      color: selected ? AppColors.primary : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: laborsAsync.when(
              loading: () => const AppLoader(),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (labors) {
                if (labors.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.groups_outlined,
                    title: 'No labors found',
                    subtitle: 'Add your first labor to get started.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  itemCount: labors.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final labor = labors[i];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        leading: CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.primary.withOpacity(0.12),
                          backgroundImage:
                              labor.photoUrl.isNotEmpty ? NetworkImage(labor.photoUrl) : null,
                          child: labor.photoUrl.isEmpty
                              ? Text(labor.name.isNotEmpty ? labor.name[0].toUpperCase() : '?',
                                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))
                              : null,
                        ),
                        title: Text(labor.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${labor.role} • ${labor.mobileNumber}'),
                        trailing: StatusChip.fromStatus(labor.status),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => LaborDetailScreen(laborId: labor.id)),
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
