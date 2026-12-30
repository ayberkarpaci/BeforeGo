import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'offline_write.dart';

/// All Firebase Authentication calls go through this class, so screens and
/// providers never import firebase_auth themselves.
///
/// Methods throw [FirebaseAuthException] on failure. AuthProvider catches it
/// and turns `e.code` into a message with authErrorMessage.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _authOverride = auth,
      _firestoreOverride = firestore;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;

  // Read lazily so a test can extend this class without starting Firebase.
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  /// Emits the signed-in user, or null after logging out. Firebase keeps the
  /// session on the device, so a reopened app starts with the same user.
  Stream<AppUser?> authStateChanges() {
    return _auth.authStateChanges().map(_toAppUser);
  }

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name.trim());

    final appUser = AppUser(
      id: user.uid,
      email: user.email ?? '',
      displayName: name.trim(),
    );
    await _saveProfile(appUser);
    return appUser;
  }

  Future<AppUser> logIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _toAppUser(credential.user)!;
  }

  Future<void> logOut() => _auth.signOut();

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Writes users/{uid} with email, displayName and createdAt. The uid is the
  /// document id, so it is not stored again inside the document. Without a
  /// connection Firestore keeps the profile on the phone and sends it later,
  /// so Sign Up does not wait for the server.
  Future<void> _saveProfile(AppUser user) {
    final data = user.toMap()..remove('id');
    data['createdAt'] = FieldValue.serverTimestamp();
    return offlineWrite(_firestore.collection('users').doc(user.id).set(data));
  }

  AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    return AppUser(
      id: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
    );
  }
}
