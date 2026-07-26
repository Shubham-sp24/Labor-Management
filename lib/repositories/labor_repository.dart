import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/labor_model.dart';
import '../services/firestore_service.dart';

class LaborRepository {
  final FirestoreService _fs;
  LaborRepository(this._fs);

  static const _col = FirestoreCollections.labors;

  Stream<List<LaborModel>> streamAll() {
    return _fs
        .streamCollection(_col, orderBy: 'name')
        .map((snap) => snap.docs.map((d) => LaborModel.fromDoc(d)).toList());
  }

  Stream<List<LaborModel>> streamActive() {
    return _fs
        .streamCollection(_col, filters: [QueryFilter.equals('status', 'active')], orderBy: 'name')
        .map((snap) => snap.docs.map((d) => LaborModel.fromDoc(d)).toList());
  }

  Future<LaborModel?> getById(String id) async {
    final doc = await _fs.getById(_col, id);
    if (!doc.exists) return null;
    return LaborModel.fromDoc(doc);
  }

  Future<String> add(LaborModel labor) async {
    final ref = await _fs.add(_col, labor.toMap());
    return ref.id;
  }

  Future<void> update(LaborModel labor) => _fs.update(_col, labor.id, labor.toMap());

  Future<void> delete(String id) => _fs.delete(_col, id);

  Future<void> setStatus(String id, String status) =>
      _fs.update(_col, id, {'status': status});

  /// Atomically adjusts a labor's running `advanceDeduction0` balance.
  /// Pass a positive [delta] when a new advance is handed out, and a
  /// negative one when a payment run recovers part of it. Uses
  /// FieldValue.increment so concurrent writes never clobber each other.
  Future<void> adjustAdvanceBalance(String id, double delta) {
    return _fs.collection(_col).doc(id).update({
      'advanceDeduction0': FieldValue.increment(delta),
    });
  }
}
