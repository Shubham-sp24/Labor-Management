import 'package:cloud_firestore/cloud_firestore.dart';

class AssignmentModel {
  final String id;
  final String siteId;
  final String siteName;
  final String laborId;
  final String laborName;
  final String role;
  final DateTime assignedDate;
  final double dailyWage;
  final String status; // active / removed
  final DateTime createdAt;

  AssignmentModel({
    required this.id,
    required this.siteId,
    required this.siteName,
    required this.laborId,
    required this.laborName,
    required this.role,
    required this.assignedDate,
    required this.dailyWage,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'siteId': siteId,
      'siteName': siteName,
      'laborId': laborId,
      'laborName': laborName,
      'role': role,
      'assignedDate': Timestamp.fromDate(assignedDate),
      'dailyWage': dailyWage,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory AssignmentModel.fromMap(String id, Map<String, dynamic> map) {
    return AssignmentModel(
      id: id,
      siteId: map['siteId'] ?? '',
      siteName: map['siteName'] ?? '',
      laborId: map['laborId'] ?? '',
      laborName: map['laborName'] ?? '',
      role: map['role'] ?? '',
      assignedDate: (map['assignedDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      dailyWage: (map['dailyWage'] ?? 0).toDouble(),
      status: map['status'] ?? 'active',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory AssignmentModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return AssignmentModel.fromMap(doc.id, doc.data() ?? {});
  }
}
