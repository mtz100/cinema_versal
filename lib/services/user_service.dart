import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class UserService {
  final CollectionReference<Map<String, dynamic>> _col = FirebaseFirestore
      .instance
      .collection('users');

  Stream<List<UserModel>> watchUsers() {
    return _col.snapshots().map((snap) {
      final users = snap.docs
          .map((doc) => UserModel.fromMap(doc.id, doc.data()))
          .toList();
      users.sort((a, b) => a.username.compareTo(b.username));
      return users;
    });
  }

  Future<void> setStatus(String uid, String status) {
    return _col.doc(uid).update({'status': status});
  }

  Future<void> setRole(String uid, String role) {
    return _col.doc(uid).update({'role': role});
  }
}
