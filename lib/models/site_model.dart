import 'package:cloud_firestore/cloud_firestore.dart';

class SiteModel {
  final String id;
  final String siteName;
  final String siteCode;
  final String ownerName;
  final String ownerContactNumber;
  final String siteAddress;
  final DateTime startDate;
  final DateTime? estimatedCompletionDate;
  final DateTime? actualCompletionDate;
  final String status; // active / onHold / completed
  final List<String> imageUrls;
  final DateTime createdAt;
  final DateTime updatedAt;

  SiteModel({
    required this.id,
    required this.siteName,
    required this.siteCode,
    required this.ownerName,
    required this.ownerContactNumber,
    required this.siteAddress,
    required this.startDate,
    this.estimatedCompletionDate,
    this.actualCompletionDate,
    required this.status,
    this.imageUrls = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  SiteModel copyWith({
    String? siteName,
    String? siteCode,
    String? ownerName,
    String? ownerContactNumber,
    String? siteAddress,
    DateTime? startDate,
    DateTime? estimatedCompletionDate,
    DateTime? actualCompletionDate,
    String? status,
    List<String>? imageUrls,
  }) {
    return SiteModel(
      id: id,
      siteName: siteName ?? this.siteName,
      siteCode: siteCode ?? this.siteCode,
      ownerName: ownerName ?? this.ownerName,
      ownerContactNumber: ownerContactNumber ?? this.ownerContactNumber,
      siteAddress: siteAddress ?? this.siteAddress,
      startDate: startDate ?? this.startDate,
      estimatedCompletionDate: estimatedCompletionDate ?? this.estimatedCompletionDate,
      actualCompletionDate: actualCompletionDate ?? this.actualCompletionDate,
      status: status ?? this.status,
      imageUrls: imageUrls ?? this.imageUrls,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'siteName': siteName,
      'siteCode': siteCode,
      'ownerName': ownerName,
      'ownerContactNumber': ownerContactNumber,
      'siteAddress': siteAddress,
      'startDate': Timestamp.fromDate(startDate),
      'estimatedCompletionDate':
          estimatedCompletionDate != null ? Timestamp.fromDate(estimatedCompletionDate!) : null,
      'actualCompletionDate':
          actualCompletionDate != null ? Timestamp.fromDate(actualCompletionDate!) : null,
      'status': status,
      'imageUrls': imageUrls,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory SiteModel.fromMap(String id, Map<String, dynamic> map) {
    return SiteModel(
      id: id,
      siteName: map['siteName'] ?? '',
      siteCode: map['siteCode'] ?? '',
      ownerName: map['ownerName'] ?? '',
      ownerContactNumber: map['ownerContactNumber'] ?? '',
      siteAddress: map['siteAddress'] ?? '',
      startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      estimatedCompletionDate: (map['estimatedCompletionDate'] as Timestamp?)?.toDate(),
      actualCompletionDate: (map['actualCompletionDate'] as Timestamp?)?.toDate(),
      status: map['status'] ?? 'active',
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory SiteModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return SiteModel.fromMap(doc.id, doc.data() ?? {});
  }
}
