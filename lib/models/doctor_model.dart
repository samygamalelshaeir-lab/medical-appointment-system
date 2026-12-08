class DoctorModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String specialty;
  final String bio;
  final String clinicName;
  final String clinicAddress;
  final double consultationFee;
  final double rating;
  final bool isAvailable;

  /// Set by the app owner once the doctor's identity has been checked. Only
  /// verified doctors are shown to patients.
  final bool isVerified;

  const DoctorModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.specialty,
    this.bio = '',
    this.clinicName = '',
    this.clinicAddress = '',
    this.consultationFee = 0,
    this.rating = 0,
    this.isAvailable = true,
    this.isVerified = false,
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
      consultationFee: (map['consultationFee'] as num?)?.toDouble() ?? 0,
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      isAvailable: map['isAvailable'] as bool? ?? true,
      isVerified: map['isVerified'] as bool? ?? false,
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
      'consultationFee': consultationFee,
      'rating': rating,
      'isAvailable': isAvailable,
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
    double? consultationFee,
    double? rating,
    bool? isAvailable,
    bool? isVerified,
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
      consultationFee: consultationFee ?? this.consultationFee,
      rating: rating ?? this.rating,
      isAvailable: isAvailable ?? this.isAvailable,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
