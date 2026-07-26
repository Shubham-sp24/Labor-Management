import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../core/constants/app_constants.dart';
import '../models/supervisor_model.dart';
import '../services/firestore_service.dart';

class SupervisorRepository {
  final FirestoreService _fs;
  SupervisorRepository(this._fs);

  static const _col = FirestoreCollections.supervisors;

  /// Strips everything but digits and keeps the last 10, so "+91
  /// 98765 43210", "9876543210", and "091-9876543210" all resolve to
  /// the same doc id. Must be used everywhere a mobile number is
  /// read or written (admin form, login form) or the same supervisor
  /// could end up under two different doc ids.
  static String normalizeMobile(String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'\D'), '');
    return digitsOnly.length > 10 ? digitsOnly.substring(digitsOnly.length - 10) : digitsOnly;
  }

  static String hashPin(String pin) => sha256.convert(utf8.encode(pin)).toString();

  Stream<List<SupervisorModel>> streamAll() {
    return _fs
        .streamCollection(_col, orderBy: 'name')
        .map((snap) => snap.docs.map((d) => SupervisorModel.fromDoc(d)).toList());
  }

  Future<SupervisorModel?> getByMobile(String mobile) async {
    final doc = await _fs.getById(_col, normalizeMobile(mobile));
    if (!doc.exists) return null;
    return SupervisorModel.fromDoc(doc);
  }

  /// Verifies mobile + PIN against Firestore. Returns the supervisor
  /// on success, null on any mismatch (wrong number, wrong PIN,
  /// inactive account) — deliberately one generic failure path so the
  /// login screen can't be used to probe which mobile numbers exist.
  Future<SupervisorModel?> verifyLogin(String mobile, String pin) async {
    final supervisor = await getByMobile(mobile);
    if (supervisor == null || !supervisor.active) return null;
    if (supervisor.pinHash != hashPin(pin)) return null;
    return supervisor;
  }

  Future<void> add(SupervisorModel supervisor) =>
      _fs.set(_col, supervisor.mobileNumber, supervisor.toMap());

  Future<void> update(SupervisorModel supervisor) =>
      _fs.set(_col, supervisor.mobileNumber, supervisor.toMap());

  Future<void> setActive(String mobile, bool active) =>
      _fs.update(_col, normalizeMobile(mobile), {'active': active});

  Future<void> delete(String mobile) => _fs.delete(_col, normalizeMobile(mobile));
}
