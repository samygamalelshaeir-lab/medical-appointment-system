class DoctorModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String specialty;
  final String bio;
  final String clinicName;
  final String clinicAddress;

  /// The clinic this doctor belongs to, so a clinic's page lists its own
  /// doctors. Empty when the doctor has not been attached to one yet.
  final String clinicId;
  final double consultationFee;

  /// What the doctor charges for an urgent visit. Zero means the clinic has
  /// not set one, and the urgent fee is then double the normal fee.
  final double urgentConsultationFee;
  final double rating;
  final bool isAvailable;

  /// Set by the app owner once the doctor's identity has been checked. Only
  /// verified doctors are shown to patients.
  final bool isVerified;

  /// Minutes the doctor is running late on [delayDate]. A delay only applies to
  /// the day it was recorded, so the next day starts on time.
  final int delayMinutes;

  /// The day [delayMinutes] belongs to, as `yyyy-mm-dd`.
  final String delayDate;

  /// Minutes one visit usually takes, set by the doctor. It is what turns the
  /// number of patients still ahead into a rough wait.
  final int averageVisitMinutes;

  /// The day the clinic's line belongs to, as `yyyy-mm-dd`. A place counted
  /// yesterday does not carry into today.
  final String queueDay;

  /// The place the clinic is seeing on [queueDay]; 0 when the clinic has not
  /// started the day.
  final int queueServing;

  /// How many urgent visits the doctor has taken on [urgentDate]. Read by
  /// patients so they know whether an urgent place is still free today.
  final int urgentUsed;
  final String urgentDate;

  /// The fee an urgent visit is shown and recorded at: the doctor's own
  /// urgent fee when they set one, otherwise twice the normal fee.
  double get effectiveUrgentFee =>
      urgentConsultationFee > 0 ? urgentConsultationFee : consultationFee * 2;

  const DoctorModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.specialty,
    this.bio = '',
    this.clinicName = '',
    this.clinicAddress = '',
    this.clinicId = '',
    this.consultationFee = 0,
    this.urgentConsultationFee = 0,
    this.rating = 0,
    this.isAvailable = true,
    this.isVerified = false,
    this.delayMinutes = 0,
    this.delayDate = '',
    this.averageVisitMinutes = 15,
    this.queueDay = '',
    this.queueServing = 0,
    this.urgentUsed = 0,
    this.urgentDate = '',
  });

  factory DoctorModel.fromMap(String uid, Map<String, dynamic> map) {
    return DoctorModel(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      specialty: map['specialty'] as String? ?? 'General Medicine',
      bio: map['bio'] as String? ?? '',
      clinicName: map['clinicName'] as String? ?? '',
      clinicAddress: map['clinicAddress'] as String? ?? '',
      clinicId: map['clinicId'] as String? ?? '',
      consultationFee: (map['consultationFee'] as num?)?.toDouble() ?? 0,
      urgentConsultationFee:
          (map['urgentConsultationFee'] as num?)?.toDouble() ?? 0,
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      isAvailable: map['isAvailable'] as bool? ?? true,
      isVerified: map['isVerified'] as bool? ?? false,
      delayMinutes: (map['delayMinutes'] as num?)?.toInt() ?? 0,
      delayDate: map['delayDate'] as String? ?? '',
      averageVisitMinutes: (map['averageVisitMinutes'] as num?)?.toInt() ?? 15,
      queueDay: map['queueDay'] as String? ?? '',
      queueServing: (map['queueServing'] as num?)?.toInt() ?? 0,
      urgentUsed: (map['urgentUsed'] as num?)?.toInt() ?? 0,
      urgentDate: map['urgentDate'] as String? ?? '',
    );
  }

  /// The fields a doctor may write about themselves. The verified flag is
  /// deliberately absent: only the app owner sets it, and the security rules
  /// reject a write that changes it.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'specialty': specialty,
      'bio': bio,
      'clinicName': clinicName,
      'clinicAddress': clinicAddress,
      'clinicId': clinicId,
      'consultationFee': consultationFee,
      'urgentConsultationFee': urgentConsultationFee,
      'rating': rating,
      'isAvailable': isAvailable,
      'delayMinutes': delayMinutes,
      'delayDate': delayDate,
      'averageVisitMinutes': averageVisitMinutes,
      'queueDay': queueDay,
      'queueServing': queueServing,
      'urgentUsed': urgentUsed,
      'urgentDate': urgentDate,
    };
  }

  DoctorModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? specialty,
    String? bio,
    String? clinicName,
    String? clinicAddress,
    String? clinicId,
    double? consultationFee,
    double? urgentConsultationFee,
    double? rating,
    bool? isAvailable,
    bool? isVerified,
    int? delayMinutes,
    String? delayDate,
    int? averageVisitMinutes,
    String? queueDay,
    int? queueServing,
    int? urgentUsed,
    String? urgentDate,
  }) {
    return DoctorModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      specialty: specialty ?? this.specialty,
      bio: bio ?? this.bio,
      clinicName: clinicName ?? this.clinicName,
      clinicAddress: clinicAddress ?? this.clinicAddress,
      clinicId: clinicId ?? this.clinicId,
      consultationFee: consultationFee ?? this.consultationFee,
      urgentConsultationFee:
          urgentConsultationFee ?? this.urgentConsultationFee,
      rating: rating ?? this.rating,
      isAvailable: isAvailable ?? this.isAvailable,
      isVerified: isVerified ?? this.isVerified,
      delayMinutes: delayMinutes ?? this.delayMinutes,
      delayDate: delayDate ?? this.delayDate,
      averageVisitMinutes: averageVisitMinutes ?? this.averageVisitMinutes,
      queueDay: queueDay ?? this.queueDay,
      queueServing: queueServing ?? this.queueServing,
      urgentUsed: urgentUsed ?? this.urgentUsed,
      urgentDate: urgentDate ?? this.urgentDate,
    );
  }
}
