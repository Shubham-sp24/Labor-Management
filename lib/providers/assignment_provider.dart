import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/assignment_model.dart';
import 'core_providers.dart';

/// Every currently-active assignment (one labor → one site each).
final activeAssignmentsProvider = StreamProvider<List<AssignmentModel>>((ref) {
  return ref.watch(assignmentRepositoryProvider).streamActive();
});

final assignmentsBySiteProvider =
    StreamProvider.family<List<AssignmentModel>, String>((ref, siteId) {
  return ref.watch(assignmentRepositoryProvider).streamBySite(siteId);
});

final assignmentsByLaborProvider =
    StreamProvider.family<List<AssignmentModel>, String>((ref, laborId) {
  return ref.watch(assignmentRepositoryProvider).streamByLabor(laborId);
});

/// Convenience lookup: "which site (if any) is this labor on right
/// now?" — built from [activeAssignmentsProvider] so the whole
/// Assignment screen only needs a single live query.
final currentSiteForLaborProvider =
    Provider.family<AssignmentModel?, String>((ref, laborId) {
  final assignments = ref.watch(activeAssignmentsProvider).valueOrNull ?? [];
  for (final a in assignments) {
    if (a.laborId == laborId) return a;
  }
  return null;
});

/// All labors currently active on a given site — built from
/// [activeAssignmentsProvider] so it doesn't need its own query
/// or Firestore index; it just filters the already-live
/// active-assignments list down to one site. Used by the Site
/// Details screen's "Assigned Labor" section and the dedicated
/// Site Assigned Labors screen.
final activeAssignmentsBySiteProvider =
    Provider.family<List<AssignmentModel>, String>((ref, siteId) {
  final assignments = ref.watch(activeAssignmentsProvider).valueOrNull ?? [];
  return assignments.where((a) => a.siteId == siteId).toList();
});
