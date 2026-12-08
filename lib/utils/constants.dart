class AppConstants {
  static const String usersCollection = 'users';
  static const String doctorsCollection = 'doctors';
  static const String slotsCollection = 'availability_slots';
  static const String appointmentsCollection = 'appointments';
  static const String clinicsCollection = 'clinics';

  /// The account that may verify doctors. The security rules allow the
  /// verified flag to be changed by this address only.
  static const String adminEmail = 'samygamalelshaeir@gmail.com';

  /// Version of the privacy policy and terms a person accepts at sign-up.
  static const String consentVersion = '2026-12-09';

  static const String rolePatient = 'patient';
  static const String roleDoctor = 'doctor';

  // Payment methods offered on the booking's payment step.
  static const String paymentVodafoneCash = 'vodafone_cash';
  static const String paymentCashAtClinic = 'cash_at_clinic';

  // Stored on the appointment while the checkout is a demo: no money moves.
  static const String paymentStatusDemo = 'demo';

  // The doctor's decision on a booking.
  static const String approvalPending = 'pending';
  static const String approvalAccepted = 'accepted';
  static const String approvalRejected = 'rejected';

  static String paymentMethodLabel(String method) {
    switch (method) {
      case paymentVodafoneCash:
        return 'Vodafone Cash';
      case paymentCashAtClinic:
        return 'Cash at the clinic';
      default:
        return method;
    }
  }

  static const List<String> specialties = [
    'General Medicine',
    'Cardiology',
    'Dermatology',
    'Pediatrics',
    'Orthopedics',
    'Neurology',
    'Ophthalmology',
    'Dentistry',
    'Gynecology',
    'Psychiatry',
  ];
}
