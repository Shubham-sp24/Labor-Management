import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentModel {
  final String id;
  final String laborId;
  final String laborName;
  final DateTime periodStart;
  final DateTime periodEnd;
  final double attendanceDays; // supports 0.5 for half days
  final double dailyWage;
  final double grossAmount;
  final double advanceDeduction;
  final double netAmount;

  /// Previously-unpaid balance (from an earlier payment run for this
  /// labor) that got folded into this run's payable amount.
  final double previousBalanceDue;

  /// Amount actually handed over on [paidDate]. May be less than
  /// [netAmount] for a partial payment.
  final double paidAmount;

  /// Whatever is left unpaid after this run (netAmount - paidAmount,
  /// never negative). Carried forward and shown again on the next
  /// payment run for this labor as [previousBalanceDue].
  final double pendingAmount;

  final DateTime paidDate;
  final String paymentMode;
  final String notes;
  final DateTime createdAt;

  /// Ids of the AttendanceModel docs this payment run settled. Used to
  /// mark those attendance days 'paid' atomically with this payment,
  /// and kept here afterwards as an audit trail of what this run covered.
  final List<String> attendanceIds;

  PaymentModel({
    required this.id,
    required this.laborId,
    required this.laborName,
    required this.periodStart,
    required this.periodEnd,
    required this.attendanceDays,
    required this.dailyWage,
    required this.grossAmount,
    required this.advanceDeduction,
    required this.netAmount,
    this.previousBalanceDue = 0,
    double? paidAmount,
    double? pendingAmount,
    required this.paidDate,
    required this.paymentMode,
    this.notes = '',
    required this.createdAt,
    this.attendanceIds = const [],
  })  : paidAmount = paidAmount ?? netAmount,
        pendingAmount = pendingAmount ?? 0;

  Map<String, dynamic> toMap() => {
        'laborId': laborId,
        'laborName': laborName,
        'periodStart': Timestamp.fromDate(periodStart),
        'periodEnd': Timestamp.fromDate(periodEnd),
        'attendanceDays': attendanceDays,
        'dailyWage': dailyWage,
        'grossAmount': grossAmount,
        'advanceDeduction': advanceDeduction,
        'netAmount': netAmount,
        'previousBalanceDue': previousBalanceDue,
        'paidAmount': paidAmount,
        'pendingAmount': pendingAmount,
        'paidDate': Timestamp.fromDate(paidDate),
        'paymentMode': paymentMode,
        'notes': notes,
        'createdAt': Timestamp.fromDate(createdAt),
        'attendanceIds': attendanceIds,
      };

  factory PaymentModel.fromMap(String id, Map<String, dynamic> map) {
    final net = (map['netAmount'] ?? 0).toDouble();
    return PaymentModel(
      id: id,
      laborId: map['laborId'] ?? '',
      laborName: map['laborName'] ?? '',
      periodStart: (map['periodStart'] as Timestamp?)?.toDate() ?? DateTime.now(),
      periodEnd: (map['periodEnd'] as Timestamp?)?.toDate() ?? DateTime.now(),
      attendanceDays: (map['attendanceDays'] ?? 0).toDouble(),
      dailyWage: (map['dailyWage'] ?? 0).toDouble(),
      grossAmount: (map['grossAmount'] ?? 0).toDouble(),
      advanceDeduction: (map['advanceDeduction'] ?? 0).toDouble(),
      netAmount: net,
      previousBalanceDue: (map['previousBalanceDue'] ?? 0).toDouble(),
      // Older payment docs won't have these two fields — treat them
      // as fully paid with nothing pending, same as before this change.
      paidAmount: (map['paidAmount'] ?? net).toDouble(),
      pendingAmount: (map['pendingAmount'] ?? 0).toDouble(),
      paidDate: (map['paidDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMode: map['paymentMode'] ?? 'Cash',
      notes: map['notes'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      attendanceIds: List<String>.from(map['attendanceIds'] ?? const []),
    );
  }

  factory PaymentModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      PaymentModel.fromMap(doc.id, doc.data() ?? {});
}
