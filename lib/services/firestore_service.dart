import 'package:cloud_firestore/cloud_firestore.dart';

/// Generic Firestore CRUD wrapper.
///
/// Every repository (LaborRepository, SiteRepository, etc.) composes
/// this service instead of talking to `FirebaseFirestore.instance`
/// directly. This keeps query logic testable and makes it trivial to
/// swap the backend later if ever needed.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> collection(String path) => _db.collection(path);

  Future<DocumentReference<Map<String, dynamic>>> add(
    String collectionPath,
    Map<String, dynamic> data,
  ) {
    return _db.collection(collectionPath).add(data);
  }

  Future<void> set(String collectionPath, String docId, Map<String, dynamic> data,
      {bool merge = true}) {
    return _db.collection(collectionPath).doc(docId).set(data, SetOptions(merge: merge));
  }

  Future<void> update(String collectionPath, String docId, Map<String, dynamic> data) {
    return _db.collection(collectionPath).doc(docId).update(data);
  }

  Future<void> delete(String collectionPath, String docId) {
    return _db.collection(collectionPath).doc(docId).delete();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getById(String collectionPath, String docId) {
    return _db.collection(collectionPath).doc(docId).get();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamCollection(
    String collectionPath, {
    List<QueryFilter>? filters,
    String? orderBy,
    bool descending = false,
  }) {
    Query<Map<String, dynamic>> query = _db.collection(collectionPath);
    if (filters != null) {
      for (final f in filters) {
        query = f.apply(query);
      }
    }
    if (orderBy != null) {
      query = query.orderBy(orderBy, descending: descending);
    }
    return query.snapshots();
  }

  Future<QuerySnapshot<Map<String, dynamic>>> getCollection(
    String collectionPath, {
    List<QueryFilter>? filters,
    String? orderBy,
    bool descending = false,
    int? limit,
  }) {
    Query<Map<String, dynamic>> query = _db.collection(collectionPath);
    if (filters != null) {
      for (final f in filters) {
        query = f.apply(query);
      }
    }
    if (orderBy != null) {
      query = query.orderBy(orderBy, descending: descending);
    }
    if (limit != null) {
      query = query.limit(limit);
    }
    return query.get();
  }

  /// Atomic multi-document write — used e.g. when marking a site
  /// "Completed" (updates Sites doc + creates CompletedSites doc together).
  WriteBatch batch() => _db.batch();

  Future<T> runTransaction<T>(Future<T> Function(Transaction) action) {
    return _db.runTransaction(action);
  }
}

/// Small helper so repositories can build `where` filters declaratively
/// without importing cloud_firestore query mechanics everywhere.
class QueryFilter {
  final String field;
  final dynamic isEqualTo;
  final dynamic isGreaterThanOrEqualTo;
  final dynamic isLessThanOrEqualTo;
  final List<dynamic>? whereIn;

  QueryFilter.equals(this.field, this.isEqualTo)
      : isGreaterThanOrEqualTo = null,
        isLessThanOrEqualTo = null,
        whereIn = null;

  QueryFilter.range(this.field, {this.isGreaterThanOrEqualTo, this.isLessThanOrEqualTo})
      : isEqualTo = null,
        whereIn = null;

  QueryFilter.whereInList(this.field, this.whereIn)
      : isEqualTo = null,
        isGreaterThanOrEqualTo = null,
        isLessThanOrEqualTo = null;

  Query<Map<String, dynamic>> apply(Query<Map<String, dynamic>> query) {
    if (isEqualTo != null) return query.where(field, isEqualTo: isEqualTo);
    if (whereIn != null) return query.where(field, whereIn: whereIn);
    Query<Map<String, dynamic>> q = query;
    if (isGreaterThanOrEqualTo != null) {
      q = q.where(field, isGreaterThanOrEqualTo: isGreaterThanOrEqualTo);
    }
    if (isLessThanOrEqualTo != null) {
      q = q.where(field, isLessThanOrEqualTo: isLessThanOrEqualTo);
    }
    return q;
  }
}
