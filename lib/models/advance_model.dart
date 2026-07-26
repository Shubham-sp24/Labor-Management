import 'package:cloud_firestore/cloud_firestore.dart';

class LaborAdvanceModel {
  final String id;
  final String laborId;
  final String laborName;
  final DateTime date;
  final double amount;
  final String reason;
  final String remarks;
  final bool settled; // true once deducted in a payment
  final DateTime createdAt;

  LaborAdvanceModel({
    required this.id,
    required this.laborId,
    required this.laborName,
    required this.date,
    required this.amount,
    required this.reason,
    this.remarks = '',
    this.settled = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'laborId': laborId,
        'laborName': laborName,
        'date': Timestamp.fromDate(date),
        'amount': amount,
        'reason': reason,
        'remarks': remarks,
        'settled': settled,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory LaborAdvanceModel.fromMap(String id, Map<String, dynamic> map) {
    return LaborAdvanceModel(
      id: id,
      laborId: map['laborId'] ?? '',
      laborName: map['laborName'] ?? '',
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      amount: (map['amount'] ?? 0).toDouble(),
      reason: map['reason'] ?? '',
      remarks: map['remarks'] ?? '',
      settled: map['settled'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory LaborAdvanceModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      LaborAdvanceModel.fromMap(doc.id, doc.data() ?? {});
}

class SiteAdvanceModel {
  final String id;
  final String siteId;
  final String siteName;
  final String sitePersonName;
  final DateTime date;
  final double amount;
  final String remarks;
  final DateTime createdAt;

  SiteAdvanceModel({
    required this.id,
    required this.siteId,
    required this.siteName,
    required this.sitePersonName,
    required this.date,
    required this.amount,
    this.remarks = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'siteId': siteId,
        'siteName': siteName,
        'sitePersonName': sitePersonName,
        'date': Timestamp.fromDate(date),
        'amount': amount,
        'remarks': remarks,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory SiteAdvanceModel.fromMap(String id, Map<String, dynamic> map) {
    return SiteAdvanceModel(
      id: id,
      siteId: map['siteId'] ?? '',
      siteName: map['siteName'] ?? '',
      sitePersonName: map['sitePersonName'] ?? '',
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      amount: (map['amount'] ?? 0).toDouble(),
      remarks: map['remarks'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory SiteAdvanceModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      SiteAdvanceModel.fromMap(doc.id, doc.data() ?? {});
}
