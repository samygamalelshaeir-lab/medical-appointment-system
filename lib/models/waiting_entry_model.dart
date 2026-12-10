import 'package:cloud_firestore/cloud_firestore.dart';

/// One patient's place in a doctor's waiting list.
///
/// The list belongs to a doctor: when a slot is freed the first entry with
/// status `waiting` is offered that slot, and the offer carries the slot and
/// the time so the patient sees exactly what they are being offered.
class WaitingEntryModel {
  final String id;
  final String clinicId;
  final String doctorId;
  final String doctorName;
  final String specialty;
  final String patientId;
  final String patientName;
  final String patientPhone;

  /// `waiting`, `offered`, `booked`, `declined`, `expired` or `cancelled`.
  final String status;
  final DateTime? createdAt;

  final String offerSlotId;
  final DateTime? offerStart;
  final DateTime? offerEnd;
  final DateTime? offeredAt;

  /// The moment the open offer lapses. The slot moves to the next patient in
  /// line when it passes without an answer.
  final DateTime? offerExpiresAt;
  final String appointmentId;

  const WaitingEntryModel({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.patientId,
    required this.patientName,
    this.clinicId = '',
    this.specialty = 'General Medicine',
    this.patientPhone = '',
    this.status = 'waiting',
    this.createdAt,
    this.offerSlotId = '',
    this.offerStart,
    this.offerEnd,
    this.offeredAt,
    this.offerExpiresAt,
    this.appointmentId = '',
  });

  bool get isWaiting => status == 'waiting';
  bool get isOffered => status == 'offered';
  bool get isActive => status == 'waiting' || status == 'offered';

  factory WaitingEntryModel.fromMap(String id, Map<String, dynamic> map) {
    return WaitingEntryModel(
      id: id,
      clinicId: map['clinicId'] as String? ?? '',
      doctorId: map['doctorId'] as String? ?? '',
      doctorName: map['doctorName'] as String? ?? '',
      specialty: map['specialty'] as String? ?? 'General Medicine',
      patientId: map['patientId'] as String? ?? '',
      patientName: map['patientName'] as String? ?? '',
      patientPhone: map['patientPhone'] as String? ?? '',
      status: map['status'] as String? ?? 'waiting',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      offerSlotId: map['offerSlotId'] as String? ?? '',
      offerStart: (map['offerStart'] as Timestamp?)?.toDate(),
      offerEnd: (map['offerEnd'] as Timestamp?)?.toDate(),
      offeredAt: (map['offeredAt'] as Timestamp?)?.toDate(),
      offerExpiresAt: (map['offerExpiresAt'] as Timestamp?)?.toDate(),
      appointmentId: map['appointmentId'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clinicId': clinicId,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'specialty': specialty,
      'patientId': patientId,
      'patientName': patientName,
      'patientPhone': patientPhone,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'offerSlotId': offerSlotId,
      'appointmentId': appointmentId,
    };
  }
}
