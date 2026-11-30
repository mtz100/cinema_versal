import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // ---------- Register ----------
  Future<UserModel> register({
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    final cleanPhone = phone.trim();

    // 1) Create the Firebase Auth account (email uniqueness is handled by Firebase)
    UserCredential cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    }

    final user = cred.user!;
    final model = UserModel(
      uid: user.uid,
      username: username.trim(),
      email: email.trim(),
      phone: cleanPhone,
    );

    // 2) Reserve the phone number + create the user document in ONE transaction
    try {
      await _db.runTransaction((tx) async {
        final phoneRef = _db.collection('phones').doc(cleanPhone);
        final phoneSnap = await tx.get(phoneRef);
        if (phoneSnap.exists) {
          throw const AuthException('This phone number is already registered');
        }
        tx.set(phoneRef, {'uid': user.uid});
        tx.set(_db.collection('users').doc(user.uid), model.toMap());
      });
    } catch (e) {
      // Roll back: remove the auth account we just created
      await user.delete();
      if (e is AuthException) rethrow;
      throw const AuthException('Registration failed. Please try again');
    }

    return model;
  }

  // ---------- Login ----------
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    UserCredential cred;
    try {
      cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    }

    final model = await getUser(cred.user!.uid);
    if (model == null) {
      await _auth.signOut();
      throw const AuthException('Account data not found');
    }
    if (!model.isActive) {
      await _auth.signOut();
      throw const AuthException('This account has been disabled');
    }
    return model;
  }

  // ---------- Logout ----------
  Future<void> logout() => _auth.signOut();

  // ---------- Get user document ----------
  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserModel.fromMap(doc.id, doc.data()!);
  }

  Stream<UserModel?> watchUser(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromMap(doc.id, doc.data()!);
    });
  }

  // ---------- Error messages ----------
  String _mapError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered';
      case 'invalid-email':
        return 'Invalid email address';
      case 'weak-password':
        return 'Password is too weak';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Try again later';
      case 'network-request-failed':
        return 'No internet connection';
      default:
        return 'Something went wrong. Please try again';
    }
  }
}
