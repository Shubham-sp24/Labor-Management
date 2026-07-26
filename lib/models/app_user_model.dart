import 'package:cloud_firestore/cloud_firestore.dart';

class AppUserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role; // admin / supervisor / labor / accountant
  final bool isActive;
  final DateTime createdAt;

  AppUserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.isActive = true,
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isSupervisor => role == 'supervisor';
  bool get isAccountant => role == 'accountant';

  /// Central permission map — extend as new modules are added.
  /// Admin always has full access; others are limited per module.
  bool can(String action) {
    if (isAdmin) return true;
    const supervisorAllowed = {
      'attendance.write',
      'labor.read',
      'site.read',
      'expense.write',
      'expense.read',
    };
    const accountantAllowed = {
      'payment.write',
      'payment.read',
      'advance.write',
      'advance.read',
      'expense.read',
      'labor.read',
      'site.read',
    };
    if (isSupervisor) return supervisorAllowed.contains(action);
    if (isAccountant) return accountantAllowed.contains(action);
    return false; // labor role: read-only own data, handled separately
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory AppUserModel.fromMap(String uid, Map<String, dynamic> map) {
    return AppUserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      role: map['role'] ?? 'supervisor',
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory AppUserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AppUserModel.fromMap(doc.id, doc.data() ?? {});
}
