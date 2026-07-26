import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/advance_model.dart';
import 'core_providers.dart';

final laborAdvancesProvider =
    StreamProvider.family<List<LaborAdvanceModel>, String>((ref, laborId) {
  return ref.watch(advanceRepositoryProvider).streamLaborAdvances(laborId);
});

final allLaborAdvancesProvider = StreamProvider<List<LaborAdvanceModel>>((ref) {
  return ref.watch(advanceRepositoryProvider).streamAllLaborAdvances();
});

final siteAdvancesProvider = StreamProvider.family<List<SiteAdvanceModel>, String>((ref, siteId) {
  return ref.watch(advanceRepositoryProvider).streamSiteAdvances(siteId);
});
