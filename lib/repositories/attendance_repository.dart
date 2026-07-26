import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../models/attendance_model.dart';
import '../services/firestore_service.dart';

class AttendanceRepository {
  final FirestoreService _fs;
  AttendanceRepository(this._fs);

  static const _col = FirestoreCollections.attendance;

  /// Doc id pattern `${laborId}_${yyyy-MM-dd}` guarantees one attendance
  /// record per labor per day — marking again simply overwrites it.
  String _docId(String laborId, DateTime date) =>
      '${laborId}_${AttendanceModel.dateKey(date)}';

  Future<void> markAttendance(AttendanceModel attendance) {
    final id = _docId(attendance.laborId, attendance.date);
    return _fs.set(_col, id, attendance.toMap());
  }

  Future<void> markBulk(List<AttendanceModel> records) async {
    final batch = _fs.batch();
    for (final r in records) {
      final id = _docId(r.laborId, r.date);
      batch.set(_fs.collection(_col).doc(id), r.toMap());
    }
    await batch.commit();
  }

  Stream<List<AttendanceModel>> streamByDate(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    return _fs
        .streamCollection(_col, filters: [
          QueryFilter.range('date', isGreaterThanOrEqualTo: start, isLessThanOrEqualTo: end),
        ])
        .map((snap) => snap.docs.map((d) => AttendanceModel.fromDoc(d)).toList());
  }

  Stream<List<AttendanceModel>> streamBySiteAndRange(
    String siteId,
    DateTime start,
    DateTime end,
  ) {
    return _fs
        .streamCollection(_col, filters: [
          QueryFilter.equals('siteId', siteId),
          QueryFilter.range('date', isGreaterThanOrEqualTo: start, isLessThanOrEqualTo: end),
        ])
        .map((snap) => snap.docs.map((d) => AttendanceModel.fromDoc(d)).toList());
  }

  Future<List<AttendanceModel>> getByLaborAndRange(
    String laborId,
    DateTime start,
    DateTime end,
  ) async {
    final snap = await _fs.getCollection(_col, filters: [
      QueryFilter.equals('laborId', laborId),
      QueryFilter.range('date', isGreaterThanOrEqualTo: start, isLessThanOrEqualTo: end),
    ]);
    return snap.docs.map((d) => AttendanceModel.fromDoc(d)).toList();
  }

  /// One-shot (non-streaming) fetch of every attendance record for a
  /// site within a date range — used by report generation, where a
  /// single snapshot read is more appropriate than a live stream.
  Future<List<AttendanceModel>> getBySiteAndRange(
    String siteId,
    DateTime start,
    DateTime end,
  ) async {
    final snap = await _fs.getCollection(_col, filters: [
      QueryFilter.equals('siteId', siteId),
      QueryFilter.range('date', isGreaterThanOrEqualTo: start, isLessThanOrEqualTo: end),
    ]);
    return snap.docs.map((d) => AttendanceModel.fromDoc(d)).toList();
  }


  /// Same as [getByLaborAndRange] but only the days that haven't been
  /// settled by a payment yet. This — not the date range alone — is
  /// what a payment run should be calculated from, otherwise re-running
  /// "Run Payment" for the same range pays the same days out again.
  Future<List<AttendanceModel>> getUnpaidByLaborAndRange(
    String laborId,
    DateTime start,
    DateTime end,
  ) async {
    final snap = await _fs.getCollection(_col, filters: [
      QueryFilter.equals('laborId', laborId),
      QueryFilter.equals('paymentStatus', 'unpaid'),
      QueryFilter.range('date', isGreaterThanOrEqualTo: start, isLessThanOrEqualTo: end),
    ]);
    return snap.docs.map((d) => AttendanceModel.fromDoc(d)).toList();
  }

  /// Queues (does not commit) updates that mark each of [records] as
  /// paid by [paymentId]. Callers add this to the same [batch] used to
  /// write the payment doc so both writes commit atomically — either
  /// the payment is created and these days are marked paid together,
  /// or neither happens.
  void markPaidInBatch(WriteBatch batch, List<AttendanceModel> records, String paymentId) {
    for (final r in records) {
      final id = _docId(r.laborId, r.date);
      batch.update(_fs.collection(_col).doc(id), {
        'paymentStatus': 'paid',
        'paymentId': paymentId,
      });
    }
  }
}
