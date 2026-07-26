import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/labor_model.dart';
import 'core_providers.dart';

final allLaborsProvider = StreamProvider<List<LaborModel>>((ref) {
  return ref.watch(laborRepositoryProvider).streamAll();
});

final activeLaborsProvider = StreamProvider<List<LaborModel>>((ref) {
  return ref.watch(laborRepositoryProvider).streamActive();
});

/// Search query typed into the Labor list screen search bar.
final laborSearchQueryProvider = StateProvider<String>((ref) => '');

/// Role filter chip selected on the Labor list screen ('All' = no filter).
final laborRoleFilterProvider = StateProvider<String>((ref) => 'All');

/// Derived, filtered list the UI actually renders.
final filteredLaborsProvider = Provider<AsyncValue<List<LaborModel>>>((ref) {
  final asyncLabors = ref.watch(allLaborsProvider);
  final query = ref.watch(laborSearchQueryProvider).toLowerCase().trim();
  final roleFilter = ref.watch(laborRoleFilterProvider);

  return asyncLabors.whenData((labors) {
    return labors.where((l) {
      final matchesQuery = query.isEmpty ||
          l.name.toLowerCase().contains(query) ||
          l.mobileNumber.contains(query);
      final matchesRole = roleFilter == 'All' || l.role == roleFilter;
      return matchesQuery && matchesRole;
    }).toList();
  });
});
