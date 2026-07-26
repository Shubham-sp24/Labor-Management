import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/assignment_model.dart';
import '../../models/labor_model.dart';
import '../../models/site_model.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/labor_provider.dart';
import '../../providers/site_provider.dart';
import '../../providers/core_providers.dart';

/// Assign, reassign (move between sites), or unassign labor.
///
/// Every labor is listed with whichever site they're currently on
/// (if any). Tapping a labor opens a sheet to assign them to a site —
/// picking a *different* site than their current one transfers them
/// (the old assignment is closed out atomically); picking "Unassign"
/// removes them from their current site with no replacement.
class AssignmentScreen extends ConsumerWidget {
  const AssignmentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final laborsAsync = ref.watch(activeLaborsProvider);
    // Kick off the active-assignments stream so currentSiteForLaborProvider
    // has data by the time the list builds.
    ref.watch(activeAssignmentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Labor Assignments')),
      body: laborsAsync.when(
        loading: () => const AppLoader(),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (labors) {
          if (labors.isEmpty) {
            return const EmptyStateView(
              icon: Icons.assignment_ind_outlined,
              title: 'No labor found',
              subtitle: 'Add active labor first, then assign them to a site.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: labors.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final labor = labors[i];
              return _LaborAssignmentTile(labor: labor);
            },
          );
        },
      ),
    );
  }
}

class _LaborAssignmentTile extends ConsumerWidget {
  final LaborModel labor;
  const _LaborAssignmentTile({required this.labor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentSiteForLaborProvider(labor.id));

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primary.withOpacity(0.12),
          child: Text(
            labor.name.isNotEmpty ? labor.name[0].toUpperCase() : '?',
            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(labor.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          current != null ? 'On site: ${current.siteName}' : 'Not assigned to any site',
          style: TextStyle(
            color: current != null ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        trailing: TextButton(
          onPressed: () => _showAssignSheet(context, ref, labor, current),
          child: Text(current != null ? 'Change' : 'Assign'),
        ),
      ),
    );
  }

  void _showAssignSheet(
    BuildContext context,
    WidgetRef ref,
    LaborModel labor,
    AssignmentModel? current,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AssignSheet(labor: labor, current: current),
    );
  }
}

class _AssignSheet extends ConsumerStatefulWidget {
  final LaborModel labor;
  final AssignmentModel? current;
  const _AssignSheet({required this.labor, required this.current});

  @override
  ConsumerState<_AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState extends ConsumerState<_AssignSheet> {
  String? _selectedSiteId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedSiteId = widget.current?.siteId;
  }

  Future<void> _assign(SiteModel site) async {
    setState(() => _isSaving = true);
    try {
      await ref.read(assignmentRepositoryProvider).assignToSite(
            laborId: widget.labor.id,
            laborName: widget.labor.name,
            siteId: site.id,
            siteName: site.siteName,
            role: widget.labor.role,
            dailyWage: widget.labor.dailyWage,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _unassign() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(assignmentRepositoryProvider).unassignLabor(widget.labor.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sitesAsync = ref.watch(activeSitesProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.current != null ? 'Reassign ${widget.labor.name}' : 'Assign ${widget.labor.name}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          if (widget.current != null) ...[
            const SizedBox(height: 4),
            Text('Currently on: ${widget.current!.siteName}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ],
          const SizedBox(height: 16),
          sitesAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (sites) {
              if (sites.isEmpty) {
                return const Text('No active sites available.',
                    style: TextStyle(color: AppColors.textSecondary));
              }
              return DropdownButtonFormField<String>(
                initialValue: _selectedSiteId,
                decoration: const InputDecoration(labelText: 'Site'),
                items: sites
                    .map((s) => DropdownMenuItem(value: s.id, child: Text(s.siteName)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedSiteId = v),
              );
            },
          ),
          const SizedBox(height: 20),
          sitesAsync.maybeWhen(
            data: (sites) => AppButton(
              label: widget.current != null ? 'Move to This Site' : 'Assign to Site',
              isLoading: _isSaving,
              onPressed: _selectedSiteId == null
                  ? null
                  : () => _assign(sites.firstWhere((s) => s.id == _selectedSiteId)),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          if (widget.current != null) ...[
            const SizedBox(height: 10),
            AppButton(
              label: 'Unassign from ${widget.current!.siteName}',
              outlined: true,
              isLoading: _isSaving,
              onPressed: _unassign,
            ),
          ],
        ],
      ),
    );
  }
}
