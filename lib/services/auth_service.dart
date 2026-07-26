import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/app_user_model.dart';

/// Thin wrapper around FirebaseAuth. Keeps all direct SDK calls in one
/// place so the rest of the app only talks to this service.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<AppUserModel?> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final uid = cred.user?.uid;
    if (uid == null) return null;
    // Force-refresh the ID token immediately. Without this, Firestore's
    // write path can briefly race the token propagation right after
    // login/logout, causing a one-shot permission-denied on the very
    // next write (e.g. Add Labor / Add Site) even though listeners
    // recover on their own a moment later.
    await cred.user?.getIdToken(true);
    return fetchUserProfile(uid);
  }

  Future<AppUserModel> registerUser({
    required String name,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final uid = cred.user!.uid;
    final profile = AppUserModel(
      uid: uid,
      name: name,
      email: email,
      phone: phone,
      role: role.name,
      createdAt: DateTime.now(),
    );
    await _firestore.collection(FirestoreCollections.users).doc(uid).set(profile.toMap());
    return profile;
  }

  Future<AppUserModel?> fetchUserProfile(String uid) async {
    final doc = await _firestore.collection(FirestoreCollections.users).doc(uid).get();
    if (!doc.exists) return null;
    return AppUserModel.fromDoc(doc);
  }

  Future<void> resetPassword(String email) => _auth.sendPasswordResetEmail(email: email);

  Future<void> signOut() => _auth.signOut();
}