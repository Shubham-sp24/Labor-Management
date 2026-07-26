import '../core/constants/app_constants.dart';
import '../models/attendance_model.dart';
import '../models/payment_model.dart';
import '../services/firestore_service.dart';
import 'attendance_repository.dart';

class PaymentRepository {
  final FirestoreService _fs;
  PaymentRepository(this._fs);

  static const _col = FirestoreCollections.payments;

  Stream<List<PaymentModel>> streamAll() {
    return _fs
        .streamCollection(_col, orderBy: 'paidDate', descending: true)
        .map((snap) => snap.docs.map((d) => PaymentModel.fromDoc(d)).toList());
  }

  Stream<List<PaymentModel>> streamByLabor(String laborId) {
    return _fs
        .streamCollection(_col,
            filters: [QueryFilter.equals('laborId', laborId)],
            orderBy: 'paidDate',
            descending: true)
        .map((snap) => snap.docs.map((d) => PaymentModel.fromDoc(d)).toList());
  }

  Future<String> add(PaymentModel payment) async {
    final ref = await _fs.add(_col, payment.toMap());
    return ref.id;
  }

  /// Creates the payment doc and marks every attendance record in
  /// [attendanceToSettle] as paid in a single atomic batch. Either both
  /// writes land or neither does — this is what stops a labor being
  /// paid twice for the same attendance days if e.g. the app is killed
  /// mid-save, or the same screen is reopened before this completes.
  Future<String> addWithAttendanceSettlement({
    required PaymentModel payment,
    required List<AttendanceModel> attendanceToSettle,
    required AttendanceRepository attendanceRepo,
  }) async {
    final batch = _fs.batch();
    final paymentRef = _fs.collection(_col).doc();

    batch.set(paymentRef, payment.toMap());
    attendanceRepo.markPaidInBatch(batch, attendanceToSettle, paymentRef.id);

    await batch.commit();
    return paymentRef.id;
  }

  /// Most recent payment run for a labor, if any — used to carry a
  /// partial-payment shortfall forward into the next run.
  Future<PaymentModel?> getLatestByLabor(String laborId) async {
    final snap = await _fs.getCollection(
      _col,
      filters: [QueryFilter.equals('laborId', laborId)],
      orderBy: 'paidDate',
      descending: true,
      limit: 1,
    );
    if (snap.docs.isEmpty) return null;
    return PaymentModel.fromDoc(snap.docs.first);
  }

  Future<void> delete(String id) => _fs.delete(_col, id);

  /// Pure calculation helper — attendanceDays already accounts for
  /// half-days (0.5) since AttendanceStatus.wageFactor is applied
  /// when the days are summed by the caller.
  static double calcGross(double attendanceDays, double dailyWage) =>
      attendanceDays * dailyWage;

  static double calcNet(double gross, double advanceDeduction) =>
      gross - advanceDeduction;
}
