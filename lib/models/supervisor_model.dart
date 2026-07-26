import 'package:cloud_firestore/cloud_firestore.dart';

/// A supervisor who logs in with mobile number + PIN instead of the
/// normal Firebase Auth email/password flow (see AuthService for
/// that path — admins and accountants still use it unchanged).
///
/// Doc id in Firestore IS the mobile number, so lookup at login time
/// is a single O(1) `get()` rather than a query — this matters
/// because the Firestore rule for this collection allows unauthenticated
/// `get` (needed since a PIN-supervisor has no request.auth yet) but
/// blocks `list`, so the app can never enumerate the collection.
class SupervisorModel {
  final String mobileNumber; // also the Firestore doc id
  final String name;

  /// SHA-256 hex digest of the PIN, never the raw PIN. See
  /// SupervisorRepository.hashPin — always hash before writing and
  /// before comparing, never store or compare plain text.
  final String pinHash;

  final String assignedSiteId;
  final String assignedSiteName;
  final bool active;
  final DateTime createdAt;

  SupervisorModel({
    required this.mobileNumber,
    required this.name,
    required this.pinHash,
    required this.assignedSiteId,
    required this.assignedSiteName,
    this.active = true,
    required this.createdAt,
  });

  SupervisorModel copyWith({
    String? name,
    String? pinHash,
    String? assignedSiteId,
    String? assignedSiteName,
    bool? active,
  }) {
    return SupervisorModel(
      mobileNumber: mobileNumber,
      name: name ?? this.name,
      pinHash: pinHash ?? this.pinHash,
      assignedSiteId: assignedSiteId ?? this.assignedSiteId,
      assignedSiteName: assignedSiteName ?? this.assignedSiteName,
      active: active ?? this.active,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'pinHash': pinHash,
      'assignedSiteId': assignedSiteId,
      'assignedSiteName': assignedSiteName,
      'active': active,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory SupervisorModel.fromMap(String mobileNumber, Map<String, dynamic> map) {
    return SupervisorModel(
      mobileNumber: mobileNumber,
      name: map['name'] ?? '',
      pinHash: map['pinHash'] ?? '',
      assignedSiteId: map['assignedSiteId'] ?? '',
      assignedSiteName: map['assignedSiteName'] ?? '',
      active: map['active'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory SupervisorModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return SupervisorModel.fromMap(doc.id, doc.data() ?? {});
  }
}
