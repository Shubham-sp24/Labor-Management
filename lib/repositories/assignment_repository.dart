import '../core/constants/app_constants.dart';
import '../models/assignment_model.dart';
import '../services/firestore_service.dart';

class AssignmentRepository {
  final FirestoreService _fs;
  AssignmentRepository(this._fs);

  static const _col = FirestoreCollections.assignments;

  Stream<List<AssignmentModel>> streamBySite(String siteId) {
    return _fs
        .streamCollection(_col, filters: [QueryFilter.equals('siteId', siteId)])
        .map((snap) => snap.docs.map((d) => AssignmentModel.fromDoc(d)).toList());
  }

  Stream<List<AssignmentModel>> streamByLabor(String laborId) {
    return _fs
        .streamCollection(_col, filters: [QueryFilter.equals('laborId', laborId)])
        .map((snap) => snap.docs.map((d) => AssignmentModel.fromDoc(d)).toList());
  }

  /// All currently-active assignments (one per labor who is on a site
  /// right now), used to drive the Assignment screen's "current site"
  /// column without a separate query per labor.
  Stream<List<AssignmentModel>> streamActive() {
    return _fs
        .streamCollection(_col, filters: [QueryFilter.equals('status', 'active')])
        .map((snap) => snap.docs.map((d) => AssignmentModel.fromDoc(d)).toList());
  }

  /// The labor's current active assignment, if any (a labor should
  /// only ever have at most one active assignment at a time).
  Future<AssignmentModel?> getActiveForLabor(String laborId) async {
    final snap = await _fs.getCollection(_col, filters: [
      QueryFilter.equals('laborId', laborId),
      QueryFilter.equals('status', 'active'),
    ]);
    if (snap.docs.isEmpty) return null;
    return AssignmentModel.fromDoc(snap.docs.first);
  }

  Future<String> add(AssignmentModel assignment) async {
    final ref = await _fs.add(_col, assignment.toMap());
    return ref.id;
  }

  Future<void> updateRole(String id, String newRole) => _fs.update(_col, id, {'role': newRole});

  Future<void> remove(String id) => _fs.update(_col, id, {'status': 'removed'});

  Future<void> delete(String id) => _fs.delete(_col, id);

  /// Assigns a labor to a site. If they already have an active
  /// assignment elsewhere, that one is closed out (status → removed)
  /// in the same batch, so moving a labor from Site A to Site B is a
  /// single atomic "reassign" rather than two separate steps that
  /// could leave them assigned to both, or neither, if one step fails.
  Future<void> assignToSite({
    required String laborId,
    required String laborName,
    required String siteId,
    required String siteName,
    required String role,
    required double dailyWage,
  }) async {
    final existing = await getActiveForLabor(laborId);

    final batch = _fs.batch();
    if (existing != null && existing.siteId != siteId) {
      batch.update(_fs.collection(_col).doc(existing.id), {'status': 'removed'});
    } else if (existing != null && existing.siteId == siteId) {
      // Already assigned to this exact site — nothing to do.
      return;
    }

    final newRef = _fs.collection(_col).doc();
    batch.set(
      newRef,
      AssignmentModel(
        id: newRef.id,
        siteId: siteId,
        siteName: siteName,
        laborId: laborId,
        laborName: laborName,
        role: role,
        assignedDate: DateTime.now(),
        dailyWage: dailyWage,
        status: 'active',
        createdAt: DateTime.now(),
      ).toMap(),
    );
    await batch.commit();
  }

  /// Unassigns (deassigns) a labor from whichever site they're
  /// currently on. Does nothing if they aren't currently assigned.
  Future<void> unassignLabor(String laborId) async {
    final existing = await getActiveForLabor(laborId);
    if (existing == null) return;
    await remove(existing.id);
  }
}
