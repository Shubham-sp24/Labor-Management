import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/app_drawer.dart';
import '../../providers/site_provider.dart';
import 'add_edit_site_screen.dart';
import 'site_detail_screen.dart';

class SiteListScreen extends ConsumerWidget {
  const SiteListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sitesAsync = ref.watch(filteredSitesProvider);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Construction Sites')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const AddEditSiteScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add Site'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: AppSearchBar(
              hint: 'Search by site name, code, or owner',
              onChanged: (v) => ref.read(siteSearchQueryProvider.notifier).state = v,
            ),
          ),
          Expanded(
            child: sitesAsync.when(
              loading: () => const AppLoader(),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (sites) {
                if (sites.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.location_city_outlined,
                    title: 'No sites found',
                    subtitle: 'Add your first construction site to get started.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  itemCount: sites.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final site = sites[i];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withOpacity(0.12),
                          child: const Icon(Icons.location_city, color: AppColors.primary),
                        ),
                        title: Text(site.siteName, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${site.siteCode} • ${site.ownerName}\nStarted ${Formatters.date(site.startDate)}'),
                        isThreeLine: true,
                        trailing: StatusChip.fromStatus(site.status),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => SiteDetailScreen(siteId: site.id)),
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
