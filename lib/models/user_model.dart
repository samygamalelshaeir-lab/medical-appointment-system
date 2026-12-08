import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/constants.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role;
  final DateTime? createdAt;

  /// True when the person ticked the consent box before the account existed.
  final bool consentAccepted;

  /// The version of the privacy policy and terms they accepted.
  final String consentVersion;

  /// When they accepted them.
  final DateTime? consentAcceptedAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.createdAt,
    this.consentAccepted = false,
    this.consentVersion = '',
    this.consentAcceptedAt,
  });

  bool get isDoctor => role == AppConstants.roleDoctor;
  bool get isPatient => role == AppConstants.rolePatient;

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      role: map['role'] as String? ?? AppConstants.rolePatient,
      createdAt: _toDateTime(map['createdAt']),
      consentAccepted: map['consentAccepted'] as bool? ?? false,
      consentVersion: map['consentVersion'] as String? ?? '',
      consentAcceptedAt: _toDateTime(map['consentAcceptedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'consentAccepted': consentAccepted,
      'consentVersion': consentVersion,
      'consentAcceptedAt': consentAcceptedAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(consentAcceptedAt!),
    };
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? role,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      createdAt: createdAt,
      consentAccepted: consentAccepted,
      consentVersion: consentVersion,
      consentAcceptedAt: consentAcceptedAt,
    );
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
