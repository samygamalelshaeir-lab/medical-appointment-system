class AppConstants {
  static const String usersCollection = 'users';
  static const String doctorsCollection = 'doctors';
  static const String slotsCollection = 'availability_slots';
  static const String appointmentsCollection = 'appointments';
  static const String waitingListCollection = 'waiting_list';
  static const String notificationsCollection = 'notifications';
  static const String clinicsCollection = 'clinics';

  /// The account that may verify doctors. The security rules allow the
  /// verified flag to be changed by this address only.
  /// Documents in this collection, keyed by uid, are the app's admins.
  /// Kept in Firestore rather than in code so the owner's address is not
  /// published in the repository.
  static const String adminsCollection = 'admins';

  /// The number shown to a clinic whose subscription has ended, written the
  /// way you want it read, for example '+20 10 1234 5678'. Leave it empty and
  /// the message simply says to contact Teblix, with no number.
  static const String supportPhone = '+201023376894';

  /// Version of the privacy policy and terms a person accepts at sign-up.
  static const String consentVersion = '2026-12-09';

  static const String rolePatient = 'patient';
  static const String roleDoctor = 'doctor';

  // Payment methods offered on the booking's payment step.
  static const String paymentVodafoneCash = 'vodafone_cash';
  static const String paymentCashAtClinic = 'cash_at_clinic';

  // Stored on the appointment while the checkout is a demo: no money moves.
  static const String paymentStatusDemo = 'demo';

  // Where an appointment came from: the patient booked a slot, or took a
  // slot the app offered them from the doctor's waiting list.
  static const String appointmentSourceBooking = 'booking';
  static const String appointmentSourceWaitingList = 'waiting_list';

  // A waiting list entry: in line, offered a freed slot, or closed.
  static const String waitingStatusWaiting = 'waiting';
  static const String waitingStatusOffered = 'offered';
  static const String waitingStatusBooked = 'booked';
  static const String waitingStatusDeclined = 'declined';
  static const String waitingStatusExpired = 'expired';
  static const String waitingStatusCancelled = 'cancelled';

  // The kinds of message a patient can receive.
  static const String notificationSlotOffer = 'slot_offer';
  static const String notificationTurnTime = 'turn_time';
  static const String notificationWaitingJoined = 'waiting_joined';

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
