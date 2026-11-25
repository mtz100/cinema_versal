import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String username;
  final String email;
  final String phone;
  final String role; // 'user' or 'admin'
  final String status; // 'active' or 'disabled'
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.username,
    required this.email,
    required this.phone,
    this.role = 'user',
    this.status = 'active',
    this.createdAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isActive => status == 'active';

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      role: map['role'] ?? 'user',
      status: map['status'] ?? 'active',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'email': email,
      'phone': phone,
      'role': role,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
