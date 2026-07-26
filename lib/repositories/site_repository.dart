import '../core/constants/app_constants.dart';
import '../models/site_model.dart';
import '../services/firestore_service.dart';

class SiteRepository {
  final FirestoreService _fs;
  SiteRepository(this._fs);

  static const _col = FirestoreCollections.sites;
  static const _completedCol = FirestoreCollections.completedSites;

  Stream<List<SiteModel>> streamAll() {
    return _fs
        .streamCollection(_col, orderBy: 'createdAt', descending: true)
        .map((snap) => snap.docs.map((d) => SiteModel.fromDoc(d)).toList());
  }

  Stream<List<SiteModel>> streamByStatus(String status) {
    return _fs
        .streamCollection(_col, filters: [QueryFilter.equals('status', status)], orderBy: 'siteName')
        .map((snap) => snap.docs.map((d) => SiteModel.fromDoc(d)).toList());
  }

  Future<SiteModel?> getById(String id) async {
    final doc = await _fs.getById(_col, id);
    if (!doc.exists) return null;
    return SiteModel.fromDoc(doc);
  }

  Future<String> add(SiteModel site) async {
    final ref = await _fs.add(_col, site.toMap());
    return ref.id;
  }

  Future<void> update(SiteModel site) => _fs.update(_col, site.id, site.toMap());

  Future<void> delete(String id) => _fs.delete(_col, id);

  /// Marks a site Completed and mirrors a summary record into
  /// `CompletedSites` in a single atomic batch, per the "Completed Site
  /// History" requirement (data kept permanently, never auto-deleted).
  Future<void> markCompleted({
    required SiteModel site,
    required Map<String, dynamic> summary,
  }) async {
    final batch = _fs.batch();
    final siteRef = _fs.collection(_col).doc(site.id);
    batch.update(siteRef, {
      'status': 'completed',
      'actualCompletionDate': DateTime.now(),
      'updatedAt': DateTime.now(),
    });
    final completedRef = _fs.collection(_completedCol).doc(site.id);
    batch.set(completedRef, {
      ...summary,
      'siteId': site.id,
      'siteName': site.siteName,
      'completedAt': DateTime.now(),
    });
    await batch.commit();
  }

  Stream<List<Map<String, dynamic>>> streamCompletedHistory() {
    return _fs
        .streamCollection(_completedCol, orderBy: 'completedAt', descending: true)
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }
}
