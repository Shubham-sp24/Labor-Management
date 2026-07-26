import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseModel {
  final String id;
  final DateTime date;
  final String siteId;
  final String siteName;
  final String category;
  final String description;
  final double amount;
  final String paidBy;
  final String billImageUrl;
  final String notes;
  final DateTime createdAt;

  /// Set only when a PIN-based supervisor adds this expense (see
  /// SupervisorModel / firestore.rules) — same purpose as
  /// AttendanceModel.markedByMobile: the rule checks this against the
  /// Supervisors collection to confirm the claim is real. Left null
  /// for admin/Firebase-Auth-supervisor writes.
  final String? addedByMobile;

  ExpenseModel({
    required this.id,
    required this.date,
    required this.siteId,
    required this.siteName,
    required this.category,
    required this.description,
    required this.amount,
    required this.paidBy,
    this.billImageUrl = '',
    this.notes = '',
    required this.createdAt,
    this.addedByMobile,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'siteId': siteId,
      'siteName': siteName,
      'category': category,
      'description': description,
      'amount': amount,
      'paidBy': paidBy,
      'billImageUrl': billImageUrl,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'addedByMobile': addedByMobile,
    };
  }

  factory ExpenseModel.fromMap(String id, Map<String, dynamic> map) {
    return ExpenseModel(
      id: id,
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      siteId: map['siteId'] ?? '',
      siteName: map['siteName'] ?? '',
      category: map['category'] ?? '',
      description: map['description'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      paidBy: map['paidBy'] ?? '',
      billImageUrl: map['billImageUrl'] ?? '',
      notes: map['notes'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      addedByMobile: map['addedByMobile'],
    );
  }

  factory ExpenseModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return ExpenseModel.fromMap(doc.id, doc.data() ?? {});
  }
}
