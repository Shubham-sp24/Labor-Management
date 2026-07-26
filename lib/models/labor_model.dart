import 'package:cloud_firestore/cloud_firestore.dart';

class LaborModel {
  final String id;
  final String name;
  final String mobileNumber;
  final String address;
  final String photoUrl;
  final String role;
  final double dailyWage;
  final DateTime joiningDate;
  final String status; // active / inactive
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Running "advance balance" this labor currently owes back to the
  /// company (i.e. money already paid out to them ahead of wages).
  /// Mirrors the `advanceDeduction0` field already present on Labor
  /// docs in Firestore. It is:
  ///  - editable directly on the Add/Edit Labor screen,
  ///  - increased whenever a new Labor Advance is recorded,
  ///  - decreased at payment time by whatever portion is deducted.
  final double advanceDeduction0;

  LaborModel({
    required this.id,
    required this.name,
    required this.mobileNumber,
    required this.address,
    required this.photoUrl,
    required this.role,
    required this.dailyWage,
    required this.joiningDate,
    required this.status,
    this.advanceDeduction0 = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == 'active';

  LaborModel copyWith({
    String? name,
    String? mobileNumber,
    String? address,
    String? photoUrl,
    String? role,
    double? dailyWage,
    DateTime? joiningDate,
    String? status,
    double? advanceDeduction0,
  }) {
    return LaborModel(
      id: id,
      name: name ?? this.name,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      address: address ?? this.address,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      dailyWage: dailyWage ?? this.dailyWage,
      joiningDate: joiningDate ?? this.joiningDate,
      status: status ?? this.status,
      advanceDeduction0: advanceDeduction0 ?? this.advanceDeduction0,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'mobileNumber': mobileNumber,
      'address': address,
      'photoUrl': photoUrl,
      'role': role,
      'dailyWage': dailyWage,
      'joiningDate': Timestamp.fromDate(joiningDate),
      'status': status,
      'advanceDeduction0': advanceDeduction0,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory LaborModel.fromMap(String id, Map<String, dynamic> map) {
    return LaborModel(
      id: id,
      name: map['name'] ?? '',
      mobileNumber: map['mobileNumber'] ?? '',
      address: map['address'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      role: map['role'] ?? '',
      dailyWage: (map['dailyWage'] ?? 0).toDouble(),
      joiningDate: (map['joiningDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: map['status'] ?? 'active',
      advanceDeduction0: (map['advanceDeduction0'] ?? 0).toDouble(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory LaborModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return LaborModel.fromMap(doc.id, doc.data() ?? {});
  }
}
