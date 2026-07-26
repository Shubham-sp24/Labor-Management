import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/app_widgets.dart';
import '../../providers/assignment_provider.dart';

/// Shows just the labors currently assigned to one site, with a
/// search bar to filter by name. Reached from Site Details ->
/// "Assigned Labor" section. Intended for quick site-wise lookup
/// and as a base for future site-wise reporting.
class SiteAssignedLaborsScreen extends ConsumerStatefulWidget {
  final String siteId;
  final String siteName;
  const SiteAssignedLaborsScreen({
    super.key,
    required this.siteId,
    required this.siteName,
  });

  @override
  ConsumerState<SiteAssignedLaborsScreen> createState() =>
      _SiteAssignedLaborsScreenState();
}

class _SiteAssignedLaborsScreenState
    extends ConsumerState<SiteAssignedLaborsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final assignments =
        ref.watch(activeAssignmentsBySiteProvider(widget.siteId));

    final filtered = _query.isEmpty
        ? assignments
        : assignments
            .where((a) =>
                a.laborName.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    return Scaffold(
      appBar: AppBar(title: Text('Assigned Labor — ${widget.siteName}')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search labor by name',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${filtered.length} labor${filtered.length == 1 ? '' : 's'} assigned',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.assignment_ind_outlined,
                    title: 'No labor found',
                    subtitle: 'No labor matches your search on this site.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final a = filtered[i];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            radius: 20,
                            backgroundColor:
                                AppColors.primary.withOpacity(0.12),
                            child: Text(
                              a.laborName.isNotEmpty
                                  ? a.laborName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(a.laborName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(a.role),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
