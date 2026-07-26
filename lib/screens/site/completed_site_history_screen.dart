import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../providers/core_providers.dart';

class CompletedSiteHistoryScreen extends ConsumerWidget {
  const CompletedSiteHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siteRepo = ref.watch(siteRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Completed Site History')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: siteRepo.streamCompletedHistory(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const AppLoader();
          final sites = snapshot.data!;
          if (sites.isEmpty) {
            return const EmptyStateView(
              icon: Icons.history,
              title: 'No completed sites yet',
              subtitle: 'Sites marked "Completed" appear here permanently.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: sites.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final s = sites[i];
              final totalExpense = (s['totalExpense'] ?? 0).toDouble();
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.verified_outlined, color: AppColors.primary),
                  title: Text(s['siteName'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('Owner: ${s['ownerName'] ?? '-'}\nTotal Cost: ${Formatters.currency(totalExpense)}'),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
