import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentModel {
  final String id;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String specialty;
  final String slotId;
  final DateTime dateTime;
  final DateTime endTime;
  final String reason;
  final String status;
  final DateTime? createdAt;

  const AppointmentModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.specialty,
    required this.slotId,
    required this.dateTime,
    required this.endTime,
    this.reason = '',
    this.status = 'upcoming',
    this.createdAt,
  });

  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';
  bool get isUpcoming =>
      !isCancelled && !isCompleted && dateTime.isAfter(DateTime.now());

  factory AppointmentModel.fromMap(String id, Map<String, dynamic> map) {
    return AppointmentModel(
      id: id,
      patientId: map['patientId'] as String? ?? '',
      patientName: map['patientName'] as String? ?? '',
      doctorId: map['doctorId'] as String? ?? '',
      doctorName: map['doctorName'] as String? ?? '',
      specialty: map['specialty'] as String? ?? '',
      slotId: map['slotId'] as String? ?? '',
      dateTime: _toDateTime(map['dateTime']) ?? DateTime.now(),
      endTime: _toDateTime(map['endTime']) ?? DateTime.now(),
      reason: map['reason'] as String? ?? '',
      status: map['status'] as String? ?? 'upcoming',
      createdAt: _toDateTime(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'specialty': specialty,
      'slotId': slotId,
      'dateTime': Timestamp.fromDate(dateTime),
      'endTime': Timestamp.fromDate(endTime),
      'reason': reason,
      'status': status,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }

  AppointmentModel copyWith({
    String? slotId,
    DateTime? dateTime,
    DateTime? endTime,
    String? reason,
    String? status,
  }) {
    return AppointmentModel(
      id: id,
      patientId: patientId,
      patientName: patientName,
      doctorId: doctorId,
      doctorName: doctorName,
      specialty: specialty,
      slotId: slotId ?? this.slotId,
      dateTime: dateTime ?? this.dateTime,
      endTime: endTime ?? this.endTime,
      reason: reason ?? this.reason,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
