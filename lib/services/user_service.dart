import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore? firestore;

  UserService({this.firestore});

  CollectionReference<Map<String, dynamic>> get _col =>
      (firestore ?? FirebaseFirestore.instance).collection('users');

  Stream<List<UserModel>> watchUsers() {
    return _col.snapshots().map((snap) {
      final users = snap.docs
          .map((doc) => UserModel.fromMap(doc.id, doc.data()))
          .toList();
      users.sort((a, b) => a.username.compareTo(b.username));
      return users;
    });
  }

  Future<void> setUserStatus({
    required UserModel user,
    required String status,
    String? currentUid,
  }) async {
    if (user.isAdmin || (currentUid != null && user.uid == currentUid)) {
      throw StateError('Admin accounts are protected and cannot be disabled.');
    }
    await setStatus(user.uid, status);
  }

  Future<void> setStatus(String uid, String status) async {
    if (status != 'active' && status != 'disabled') {
      throw ArgumentError('Invalid status: $status');
    }
    final doc = await _col.doc(uid).get();
    if (doc.exists && doc.data()?['role'] == 'admin') {
      throw StateError('Admin accounts are protected and cannot be disabled.');
    }
    await _col.doc(uid).update({'status': status});
  }
}
