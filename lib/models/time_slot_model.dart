import 'package:cloud_firestore/cloud_firestore.dart';

class TimeSlotModel {
  final String id;
  final String doctorId;
  final DateTime startTime;
  final DateTime endTime;
  final String status;
  final String? bookedBy;
  final String? appointmentId;

  /// True when this slot is an online video consultation instead of a visit
  /// to the clinic.
  final bool isOnline;

  const TimeSlotModel({
    required this.id,
    required this.doctorId,
    required this.startTime,
    required this.endTime,
    this.status = 'available',
    this.bookedBy,
    this.appointmentId,
    this.isOnline = false,
  });

  bool get isAvailable => status == 'available';
  bool get isBooked => status == 'booked';
  bool get isPast => startTime.isBefore(DateTime.now());

  factory TimeSlotModel.fromMap(String id, Map<String, dynamic> map) {
    return TimeSlotModel(
      id: id,
      doctorId: map['doctorId'] as String? ?? '',
      startTime: _toDateTime(map['startTime']) ?? DateTime.now(),
      endTime: _toDateTime(map['endTime']) ?? DateTime.now(),
      status: map['status'] as String? ?? 'available',
      bookedBy: map['bookedBy'] as String?,
      appointmentId: map['appointmentId'] as String?,
      isOnline: map['isOnline'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'doctorId': doctorId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'status': status,
      'bookedBy': bookedBy,
      'appointmentId': appointmentId,
      'isOnline': isOnline,
    };
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
