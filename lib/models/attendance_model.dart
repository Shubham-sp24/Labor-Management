import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceModel {
  final String id;
  final DateTime date;
  final String siteId;
  final String siteName;
  final String laborId;
  final String laborName;
  final String status; // present / halfDay / absent
  final double overtimeHours;
  final String remarks;
  final DateTime createdAt;

  /// 'unpaid' until a payment run settles this attendance day, then
  /// 'paid'. Drives which days are selectable for a new payment run —
  /// this (not date range alone) is what stops the same day being
  /// paid out more than once.
  final String paymentStatus;

  /// Id of the PaymentModel doc that settled this attendance day, if any.
  final String? paymentId;

  /// Set only when a PIN-based supervisor (see SupervisorModel) marks
  /// this record. The Firestore rule for Attendance create/update
  /// checks this against the Supervisors collection to confirm the
  /// claimed mobile number is an active supervisor assigned to this
  /// exact siteId — see firestore.rules. Left null for writes made by
  /// admin/Firebase-Auth supervisor, which are authorized the normal way.
  final String? markedByMobile;

  AttendanceModel({
    required this.id,
    required this.date,
    required this.siteId,
    required this.siteName,
    required this.laborId,
    required this.laborName,
    required this.status,
    this.overtimeHours = 0,
    this.remarks = '',
    required this.createdAt,
    this.paymentStatus = 'unpaid',
    this.paymentId,
    this.markedByMobile,
  });

  /// Convenience getter: yyyy-MM-dd string, used to build a unique
  /// doc id of `${laborId}_${dateKey}` so a labor can't be marked twice
  /// for the same day (upsert instead of duplicate entries).
  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'siteId': siteId,
      'siteName': siteName,
      'laborId': laborId,
      'laborName': laborName,
      'status': status,
      'overtimeHours': overtimeHours,
      'remarks': remarks,
      'createdAt': Timestamp.fromDate(createdAt),
      'paymentStatus': paymentStatus,
      'paymentId': paymentId,
      'markedByMobile': markedByMobile,
    };
  }

  factory AttendanceModel.fromMap(String id, Map<String, dynamic> map) {
    return AttendanceModel(
      id: id,
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      siteId: map['siteId'] ?? '',
      siteName: map['siteName'] ?? '',
      laborId: map['laborId'] ?? '',
      laborName: map['laborName'] ?? '',
      status: map['status'] ?? 'present',
      overtimeHours: (map['overtimeHours'] ?? 0).toDouble(),
      remarks: map['remarks'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      // Older attendance docs predate this field — treat them as
      // unpaid rather than crash/omit, so they surface for settlement.
      paymentStatus: map['paymentStatus'] ?? 'unpaid',
      paymentId: map['paymentId'],
      markedByMobile: map['markedByMobile'],
    );
  }

  factory AttendanceModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return AttendanceModel.fromMap(doc.id, doc.data() ?? {});
  }
}
