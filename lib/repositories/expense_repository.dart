import '../core/constants/app_constants.dart';
import '../models/expense_model.dart';
import '../services/firestore_service.dart';

class ExpenseRepository {
  final FirestoreService _fs;
  ExpenseRepository(this._fs);

  static const _col = FirestoreCollections.expenses;

  Stream<List<ExpenseModel>> streamAll() {
    return _fs
        .streamCollection(_col, orderBy: 'date', descending: true)
        .map((snap) => snap.docs.map((d) => ExpenseModel.fromDoc(d)).toList());
  }

  Stream<List<ExpenseModel>> streamBySite(String siteId) {
    return _fs
        .streamCollection(_col, filters: [QueryFilter.equals('siteId', siteId)], orderBy: 'date', descending: true)
        .map((snap) => snap.docs.map((d) => ExpenseModel.fromDoc(d)).toList());
  }

  Future<String> add(ExpenseModel expense) async {
    final ref = await _fs.add(_col, expense.toMap());
    return ref.id;
  }

  Future<void> update(ExpenseModel expense) => _fs.update(_col, expense.id, expense.toMap());

  Future<void> delete(String id) => _fs.delete(_col, id);
}
