import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentModel {
  final String id;
  final String patientId;
  final String patientName;

  /// The patient's phone number as they entered it on their profile, copied
  /// onto the appointment so the doctor's side can send the WhatsApp
  /// confirmation. A doctor cannot read the patient's private profile, so the
  /// number has to travel with the appointment.
  final String patientPhone;
  final String doctorId;
  final String doctorName;
  final String specialty;
  final String slotId;
  final DateTime dateTime;
  final DateTime endTime;
  final String reason;
  final String paymentMethod;

  /// The consultation fee recorded with this booking, at the rate that applied
  /// when the patient booked. The app only records and shows it; no money moves
  /// through it.
  final double fee;
  final String paymentStatus;

  /// True when the appointment is an online video consultation.
  final bool isOnline;

  /// Browser link for the video call of an online consultation.
  final String meetingUrl;

  /// Set by the doctor once the patient's Vodafone Cash transfer arrived.
  final bool feeReceived;

  /// The doctor's decision on the booking: `pending`, `accepted` or `rejected`.
  ///
  /// Records created before the doctor's approval step have no value here and
  /// are treated as accepted.
  final String approval;
  final String status;

  /// `booking` when the patient booked a slot, `waiting_list` when the app
  /// offered them a slot freed from the doctor's waiting list.
  final String source;

  /// Set by the doctor when the patient did not turn up.
  final bool noShow;
  final DateTime? createdAt;

  /// True when the patient asked for this visit to be treated as urgent.
  final bool urgent;

  /// One line from the patient on why the visit is urgent.
  final String urgentReason;

  /// `pending` while the doctor still has to answer, then `approved` or
  /// `declined`. Empty on an ordinary booking.
  final String urgentStatus;

  /// Who answered the urgent request, and when. Kept as the audit line.
  final String urgentDecidedBy;
  final DateTime? urgentDecidedAt;

  /// The patient's place in the doctor's day, 1 for the first patient. Set by
  /// the doctor's app, which is the side that can see the whole queue; 0 means
  /// it has not been worked out yet.
  final int position;

  const AppointmentModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    this.patientPhone = '',
    required this.doctorId,
    required this.doctorName,
    required this.specialty,
    required this.slotId,
    required this.dateTime,
    required this.endTime,
    this.reason = '',
    this.paymentMethod = '',
    this.fee = 0,
    this.paymentStatus = '',
    this.isOnline = false,
    this.meetingUrl = '',
    this.feeReceived = false,
    this.approval = 'pending',
    this.status = 'upcoming',
    this.source = 'booking',
    this.noShow = false,
    this.createdAt,
    this.position = 0,
    this.urgent = false,
    this.urgentReason = '',
    this.urgentStatus = '',
    this.urgentDecidedBy = '',
    this.urgentDecidedAt,
  });

  /// True once the doctor has answered the urgent request.
  bool get isUrgent => urgent;

  bool get urgentIsPending => urgent && urgentStatus == 'pending';
  bool get urgentIsApproved => urgent && urgentStatus == 'approved';
  bool get urgentIsDeclined => urgent && urgentStatus == 'declined';

  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';
  bool get isUpcoming =>
      !isCancelled && !isCompleted && dateTime.isAfter(DateTime.now());

  /// True once the patient went through the payment step for this booking.
  bool get hasPayment => paymentMethod.isNotEmpty;

  bool get isPendingApproval => approval == 'pending';
  bool get isRejected => approval == 'rejected';
  bool get isAccepted => approval == 'accepted' || approval.isEmpty;

  /// True while the doctor still has to accept or reject the booking.
  bool get needsDoctorDecision => isPendingApproval && isUpcoming;

  factory AppointmentModel.fromMap(String id, Map<String, dynamic> map) {
    return AppointmentModel(
      id: id,
      patientId: map['patientId'] as String? ?? '',
      patientName: map['patientName'] as String? ?? '',
      patientPhone: map['patientPhone'] as String? ?? '',
      doctorId: map['doctorId'] as String? ?? '',
      doctorName: map['doctorName'] as String? ?? '',
      specialty: map['specialty'] as String? ?? '',
      slotId: map['slotId'] as String? ?? '',
      dateTime: _toDateTime(map['dateTime']) ?? DateTime.now(),
      endTime: _toDateTime(map['endTime']) ?? DateTime.now(),
      reason: map['reason'] as String? ?? '',
      paymentMethod: map['paymentMethod'] as String? ?? '',
      fee: (map['fee'] as num?)?.toDouble() ?? 0,
      paymentStatus: map['paymentStatus'] as String? ?? '',
      isOnline: map['isOnline'] as bool? ?? false,
      meetingUrl: map['meetingUrl'] as String? ?? '',
      feeReceived: map['feeReceived'] as bool? ?? false,
      approval: map['approval'] as String? ?? '',
      status: map['status'] as String? ?? 'upcoming',
      source: map['source'] as String? ?? 'booking',
      noShow: map['noShow'] as bool? ?? false,
      createdAt: _toDateTime(map['createdAt']),
      position: (map['position'] as num?)?.toInt() ?? 0,
      urgent: map['urgent'] as bool? ?? false,
      urgentReason: map['urgentReason'] as String? ?? '',
      urgentStatus: map['urgentStatus'] as String? ?? '',
      urgentDecidedBy: map['urgentDecidedBy'] as String? ?? '',
      urgentDecidedAt: _toDateTime(map['urgentDecidedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'patientPhone': patientPhone,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'specialty': specialty,
      'slotId': slotId,
      'dateTime': Timestamp.fromDate(dateTime),
      'endTime': Timestamp.fromDate(endTime),
      'reason': reason,
      'paymentMethod': paymentMethod,
      'fee': fee,
      'paymentStatus': paymentStatus,
      'isOnline': isOnline,
      'meetingUrl': meetingUrl,
      'feeReceived': feeReceived,
      'approval': approval,
      'status': status,
      'source': source,
      'noShow': noShow,
      'position': position,
      'urgent': urgent,
      'urgentReason': urgentReason,
      'urgentStatus': urgentStatus,
      'urgentDecidedBy': urgentDecidedBy,
      'urgentDecidedAt':
          urgentDecidedAt == null ? null : Timestamp.fromDate(urgentDecidedAt!),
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
    String? paymentMethod,
    String? paymentStatus,
    bool? isOnline,
    String? meetingUrl,
    bool? feeReceived,
    String? approval,
    String? status,
  }) {
    return AppointmentModel(
      id: id,
      patientId: patientId,
      patientName: patientName,
      patientPhone: patientPhone,
      doctorId: doctorId,
      doctorName: doctorName,
      specialty: specialty,
      slotId: slotId ?? this.slotId,
      dateTime: dateTime ?? this.dateTime,
      endTime: endTime ?? this.endTime,
      reason: reason ?? this.reason,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      isOnline: isOnline ?? this.isOnline,
      meetingUrl: meetingUrl ?? this.meetingUrl,
      feeReceived: feeReceived ?? this.feeReceived,
      approval: approval ?? this.approval,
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
