import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/site_model.dart';
import 'core_providers.dart';

final allSitesProvider = StreamProvider<List<SiteModel>>((ref) {
  return ref.watch(siteRepositoryProvider).streamAll();
});

final activeSitesProvider = StreamProvider<List<SiteModel>>((ref) {
  return ref.watch(siteRepositoryProvider).streamByStatus('active');
});

final completedSitesProvider = StreamProvider<List<SiteModel>>((ref) {
  return ref.watch(siteRepositoryProvider).streamByStatus('completed');
});

final siteSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredSitesProvider = Provider<AsyncValue<List<SiteModel>>>((ref) {
  final asyncSites = ref.watch(allSitesProvider);
  final query = ref.watch(siteSearchQueryProvider).toLowerCase().trim();

  return asyncSites.whenData((sites) {
    if (query.isEmpty) return sites;
    return sites
        .where((s) =>
            s.siteName.toLowerCase().contains(query) ||
            s.siteCode.toLowerCase().contains(query) ||
            s.ownerName.toLowerCase().contains(query))
        .toList();
  });
});

/// The site currently selected for detail/assignment/attendance screens.
final selectedSiteIdProvider = StateProvider<String?>((ref) => null);
