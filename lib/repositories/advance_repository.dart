import '../core/constants/app_constants.dart';
import '../models/advance_model.dart';
import '../services/firestore_service.dart';

class AdvanceRepository {
  final FirestoreService _fs;
  AdvanceRepository(this._fs);

  static const _laborCol = FirestoreCollections.laborAdvances;
  static const _siteCol = FirestoreCollections.siteAdvances;

  // --- Labor advances ---
  Stream<List<LaborAdvanceModel>> streamLaborAdvances(String laborId) {
    return _fs
        .streamCollection(_laborCol, filters: [QueryFilter.equals('laborId', laborId)], orderBy: 'date', descending: true)
        .map((snap) => snap.docs.map((d) => LaborAdvanceModel.fromDoc(d)).toList());
  }

  Stream<List<LaborAdvanceModel>> streamAllLaborAdvances() {
    return _fs
        .streamCollection(_laborCol, orderBy: 'date', descending: true)
        .map((snap) => snap.docs.map((d) => LaborAdvanceModel.fromDoc(d)).toList());
  }

  /// Unsettled advances are the ones a payment run should deduct.
  Future<List<LaborAdvanceModel>> getUnsettledForLabor(String laborId) async {
    final snap = await _fs.getCollection(_laborCol, filters: [
      QueryFilter.equals('laborId', laborId),
      QueryFilter.equals('settled', false),
    ]);
    return snap.docs.map((d) => LaborAdvanceModel.fromDoc(d)).toList();
  }

  Future<String> addLaborAdvance(LaborAdvanceModel advance) async {
    final ref = await _fs.add(_laborCol, advance.toMap());
    return ref.id;
  }

  Future<void> markLaborAdvanceSettled(String id) => _fs.update(_laborCol, id, {'settled': true});

  Future<void> deleteLaborAdvance(String id) => _fs.delete(_laborCol, id);

  // --- Site advances ---
  Stream<List<SiteAdvanceModel>> streamSiteAdvances(String siteId) {
    return _fs
        .streamCollection(_siteCol, filters: [QueryFilter.equals('siteId', siteId)], orderBy: 'date', descending: true)
        .map((snap) => snap.docs.map((d) => SiteAdvanceModel.fromDoc(d)).toList());
  }

  Future<String> addSiteAdvance(SiteAdvanceModel advance) async {
    final ref = await _fs.add(_siteCol, advance.toMap());
    return ref.id;
  }

  Future<void> deleteSiteAdvance(String id) => _fs.delete(_siteCol, id);
}
