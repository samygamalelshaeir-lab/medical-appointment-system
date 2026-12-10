import 'package:cloud_firestore/cloud_firestore.dart';

/// A message the app shows the patient: a freed slot offered to them, a new
/// turn time, or a confirmation that they joined a waiting list.
///
/// Only facts are stored. The sentence is built in the app in the language the
/// patient is reading, so one document reads correctly in Arabic and English.
class PatientNotificationModel {
  final String id;
  final String patientId;

  /// `slot_offer`, `turn_time` or `waiting_joined`.
  final String kind;
  final String doctorId;
  final String doctorName;
  final String slotId;
  final String waitingEntryId;
  final String appointmentId;
  final DateTime? startAt;

  /// For a slot offer: the moment the offer lapses.
  final DateTime? expiresAt;
  final int position;
  final bool read;
  final DateTime? createdAt;

  const PatientNotificationModel({
    required this.id,
    required this.patientId,
    required this.kind,
    this.doctorId = '',
    this.doctorName = '',
    this.slotId = '',
    this.waitingEntryId = '',
    this.appointmentId = '',
    this.startAt,
    this.expiresAt,
    this.position = 0,
    this.read = false,
    this.createdAt,
  });

  factory PatientNotificationModel.fromMap(String id, Map<String, dynamic> map) {
    return PatientNotificationModel(
      id: id,
      patientId: map['patientId'] as String? ?? '',
      kind: map['kind'] as String? ?? '',
      doctorId: map['doctorId'] as String? ?? '',
      doctorName: map['doctorName'] as String? ?? '',
      slotId: map['slotId'] as String? ?? '',
      waitingEntryId: map['waitingEntryId'] as String? ?? '',
      appointmentId: map['appointmentId'] as String? ?? '',
      startAt: (map['startAt'] as Timestamp?)?.toDate(),
      expiresAt: (map['expiresAt'] as Timestamp?)?.toDate(),
      position: (map['position'] as num?)?.toInt() ?? 0,
      read: map['read'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'kind': kind,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'slotId': slotId,
      'waitingEntryId': waitingEntryId,
      'appointmentId': appointmentId,
      'startAt': startAt == null ? null : Timestamp.fromDate(startAt!),
      'expiresAt': expiresAt == null ? null : Timestamp.fromDate(expiresAt!),
      'position': position,
      'read': read,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
