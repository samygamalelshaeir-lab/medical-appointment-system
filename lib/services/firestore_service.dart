import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/appointment_model.dart';
import '../models/clinic_model.dart';
import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';
import '../utils/meeting_link.dart';

class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(AppConstants.usersCollection);

  CollectionReference<Map<String, dynamic>> get _doctors =>
      _firestore.collection(AppConstants.doctorsCollection);

  CollectionReference<Map<String, dynamic>> get _slots =>
      _firestore.collection(AppConstants.slotsCollection);

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _firestore.collection(AppConstants.appointmentsCollection);

  CollectionReference<Map<String, dynamic>> get _clinics =>
      _firestore.collection(AppConstants.clinicsCollection);

  // ---------------------------------------------------------------------------
  // Users and doctor profiles
  // ---------------------------------------------------------------------------

  Stream<UserModel?> userStream(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return UserModel.fromMap(snapshot.id, data);
    });
  }

  Future<void> updateUserProfile(UserModel user) async {
    await _users.doc(user.uid).update({
      'name': user.name,
      'phone': user.phone,
      'email': user.email,
    });

    if (user.isDoctor) {
      await _doctors.doc(user.uid).set(
        {
          'name': user.name,
          'phone': user.phone,
          'email': user.email,
        },
        SetOptions(merge: true),
      );
    }
  }

  /// Doctor profiles in name order. [verifiedOnly] is what a patient gets:
  /// only the doctors whose identity the app owner has checked. [clinicId]
  /// narrows the list to one clinic, which is what a clinic's own link shows.
  Stream<List<DoctorModel>> doctorsStream({
    bool verifiedOnly = false,
    String? clinicId,
  }) {
    return _doctors.orderBy('name').snapshots().map((snapshot) {
      var doctors = snapshot.docs
          .map((doc) => DoctorModel.fromMap(doc.id, doc.data()))
          .toList();
      if (verifiedOnly) {
        doctors = doctors.where((doctor) => doctor.isVerified).toList();
      }
      if (clinicId != null) {
        doctors =
            doctors.where((doctor) => doctor.clinicId == clinicId).toList();
      }
      return doctors;
    });
  }

  /// Marks a doctor as verified, or removes the mark. Only the owner account
  /// may do this; the security rules reject the write for anybody else.
  Future<void> setDoctorVerified(String doctorId, bool verified) async {
    await _doctors.doc(doctorId).update({'isVerified': verified});
  }

  Stream<DoctorModel?> doctorStream(String uid) {
    return _doctors.doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return DoctorModel.fromMap(snapshot.id, data);
    });
  }

  Future<void> updateDoctorProfile(DoctorModel doctor) async {
    await _doctors.doc(doctor.uid).set(doctor.toMap(), SetOptions(merge: true));
    await _users.doc(doctor.uid).update({
      'name': doctor.name,
      'phone': doctor.phone,
      'email': doctor.email,
    });
  }

  // ---------------------------------------------------------------------------
  // Clinics
  // ---------------------------------------------------------------------------

  /// Every clinic, in name order. The admin screen shows all of them, active
  /// or not; a clinic's own entry link only opens an active one.
  Stream<List<ClinicModel>> clinicsStream({bool activeOnly = false}) {
    return _clinics.orderBy('name').snapshots().map((snapshot) {
      final clinics = snapshot.docs
          .map((doc) => ClinicModel.fromMap(doc.id, doc.data()))
          .toList();
      if (!activeOnly) return clinics;
      return clinics.where((clinic) => clinic.active).toList();
    });
  }

  Stream<ClinicModel?> clinicStream(String clinicId) {
    if (clinicId.isEmpty) return Stream<ClinicModel?>.value(null);
    return _clinics.doc(clinicId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return ClinicModel.fromMap(snapshot.id, data);
    });
  }

  /// Adds a clinic and returns its id, which is what the clinic's link uses.
  Future<String> createClinic(ClinicModel clinic) async {
    final ref = await _clinics.add(clinic.toMap());
    return ref.id;
  }

  Future<void> updateClinic(ClinicModel clinic) async {
    await _clinics.doc(clinic.id).set(clinic.toMap(), SetOptions(merge: true));
  }

  Future<void> deleteClinic(String clinicId) async {
    await _clinics.doc(clinicId).delete();
  }

  /// Attaches a doctor to a clinic, or detaches them when [clinicId] is empty.
  Future<void> setDoctorClinic(
    String doctorId, {
    required String clinicId,
    required String clinicName,
  }) async {
    await _doctors.doc(doctorId).update({
      'clinicId': clinicId,
      'clinicName': clinicName,
    });
  }

  // ---------------------------------------------------------------------------
  // Availability slots
  // ---------------------------------------------------------------------------

  /// Records the person's agreement to the privacy policy and terms.
  ///
  /// Used both at sign-up and by an older account that has no consent record
  /// yet. The security rules accept this write once and never again.
  Future<void> recordConsent(String uid) async {
    await _users.doc(uid).update({
      'consentAccepted': true,
      'consentVersion': AppConstants.consentVersion,
      'consentAcceptedAt': FieldValue.serverTimestamp(),
    });
  }

  /// The slots a patient may see: free ones only.
  ///
  /// A booked slot is not readable by other people, so the patient view asks
  /// Firestore for available slots and never receives the booking fields.
  Stream<List<TimeSlotModel>> availableSlotsForDoctor(String doctorId) {
    return _slots
        .where('doctorId', isEqualTo: doctorId)
        .where('status', isEqualTo: 'available')
        .orderBy('startTime')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => TimeSlotModel.fromMap(doc.id, doc.data()))
          .where((slot) => !slot.isPast)
          .toList();
    });
  }

  Stream<List<TimeSlotModel>> slotsForDoctor(
    String doctorId, {
    bool onlyAvailable = false,
  }) {
    return _slots
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('startTime')
        .snapshots()
        .map((snapshot) {
      final slots = snapshot.docs
          .map((doc) => TimeSlotModel.fromMap(doc.id, doc.data()))
          .where((slot) => !slot.isPast)
          .toList();
      if (!onlyAvailable) return slots;
      return slots.where((slot) => slot.isAvailable).toList();
    });
  }

  Future<void> addSlot({
    required String doctorId,
    required DateTime startTime,
    required DateTime endTime,
    bool isOnline = false,
  }) async {
    if (!endTime.isAfter(startTime)) {
      throw const AppError(AppErrorKind.endBeforeStart);
    }
    if (startTime.isBefore(DateTime.now())) {
      throw const AppError(AppErrorKind.slotInPast);
    }

    final sameDayStart = DateTime(startTime.year, startTime.month, startTime.day);
    final sameDayEnd = sameDayStart.add(const Duration(days: 1));
    final existing = await _slots
        .where('doctorId', isEqualTo: doctorId)
        .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(sameDayStart))
        .where('startTime', isLessThan: Timestamp.fromDate(sameDayEnd))
        .get();

    final overlaps = existing.docs.any((doc) {
      final slot = TimeSlotModel.fromMap(doc.id, doc.data());
      return startTime.isBefore(slot.endTime) && endTime.isAfter(slot.startTime);
    });
    if (overlaps) {
      throw const AppError(AppErrorKind.slotOverlaps);
    }

    final slot = TimeSlotModel(
      id: '',
      doctorId: doctorId,
      startTime: startTime,
      endTime: endTime,
      isOnline: isOnline,
    );
    await _slots.add(slot.toMap());
  }

  Future<void> deleteSlot(String slotId) async {
    final ref = _slots.doc(slotId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) return;
      final slot = TimeSlotModel.fromMap(snapshot.id, snapshot.data()!);
      if (slot.isBooked) {
        throw const AppError(AppErrorKind.slotBooked);
      }
      transaction.delete(ref);
    });
  }

  // ---------------------------------------------------------------------------
  // Appointments
  // ---------------------------------------------------------------------------

  /// Books a slot atomically.
  ///
  /// The slot is re-read inside a Firestore transaction and its status is
  /// checked before the appointment is created. If another patient books the
  /// same slot first, this transaction fails instead of double-booking it.
  ///
  /// The booking starts as `pending`: the doctor has to accept it before the
  /// patient sees it as confirmed. An online slot also gets a video room link
  /// the patient can open in the browser once the doctor accepts.
  Future<String> bookAppointment({
    required UserModel patient,
    required DoctorModel doctor,
    required TimeSlotModel slot,
    required String reason,
    required String paymentMethod,
  }) async {
    final slotRef = _slots.doc(slot.id);
    final appointmentRef = _appointments.doc();

    await _firestore.runTransaction((transaction) async {
      final slotSnapshot = await transaction.get(slotRef);
      if (!slotSnapshot.exists) {
        throw const AppError(AppErrorKind.slotMissing);
      }

      final currentSlot =
          TimeSlotModel.fromMap(slotSnapshot.id, slotSnapshot.data()!);
      if (!currentSlot.isAvailable || currentSlot.isPast) {
        throw const AppError(AppErrorKind.slotUnavailable);
      }

      final appointment = AppointmentModel(
        id: appointmentRef.id,
        patientId: patient.uid,
        patientName: patient.name,
        doctorId: doctor.uid,
        doctorName: doctor.name,
        specialty: doctor.specialty,
        slotId: currentSlot.id,
        dateTime: currentSlot.startTime,
        endTime: currentSlot.endTime,
        reason: reason.trim(),
        paymentMethod: paymentMethod,
        paymentStatus: AppConstants.paymentStatusDemo,
        approval: AppConstants.approvalPending,
        isOnline: currentSlot.isOnline,
        meetingUrl: currentSlot.isOnline ? newMeetingLink() : '',
        status: 'upcoming',
      );

      transaction.set(appointmentRef, appointment.toMap());
      transaction.update(slotRef, {
        'status': 'booked',
        'bookedBy': patient.uid,
        'appointmentId': appointmentRef.id,
      });
    });

    return appointmentRef.id;
  }

  Stream<List<AppointmentModel>> patientAppointments(String patientId) {
    return _appointments
        .where('patientId', isEqualTo: patientId)
        .orderBy('dateTime', descending: true)
        .snapshots()
        .map(_mapAppointments);
  }

  Stream<List<AppointmentModel>> doctorAppointments(String doctorId) {
    return _appointments
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('dateTime', descending: true)
        .snapshots()
        .map(_mapAppointments);
  }

  List<AppointmentModel> _mapAppointments(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map((doc) => AppointmentModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  /// Records the doctor's decision on a booking.
  ///
  /// Accepting only flips the approval flag. Rejecting also cancels the
  /// appointment and frees the slot, so another patient can book it.
  Future<void> setApproval(
    AppointmentModel appointment,
    String approval,
  ) async {
    final appointmentRef = _appointments.doc(appointment.id);

    if (approval != AppConstants.approvalRejected) {
      await appointmentRef.update({'approval': approval});
      return;
    }

    final slotRef = _slots.doc(appointment.slotId);
    await _firestore.runTransaction((transaction) async {
      final appointmentSnapshot = await transaction.get(appointmentRef);
      if (!appointmentSnapshot.exists) {
        throw const AppError(AppErrorKind.appointmentMissing);
      }

      // Firestore transactions require all reads before any writes.
      final slotSnapshot = await transaction.get(slotRef);

      transaction.update(appointmentRef, {
        'approval': AppConstants.approvalRejected,
        'status': 'cancelled',
      });

      if (slotSnapshot.exists) {
        final slot = TimeSlotModel.fromMap(slotSnapshot.id, slotSnapshot.data()!);
        if (slot.appointmentId == appointment.id) {
          transaction.update(slotRef, {
            'status': 'available',
            'bookedBy': null,
            'appointmentId': null,
          });
        }
      }
    });
  }

  /// Marks an online consultation fee as received from the patient.
  ///
  /// The fee itself is sent directly between the patient and the doctor by
  /// Vodafone Cash; the app only records that the doctor confirmed it.
  Future<void> setFeeReceived(
    AppointmentModel appointment,
    bool received,
  ) async {
    await _appointments
        .doc(appointment.id)
        .update({'feeReceived': received});
  }

  Future<void> cancelAppointment(AppointmentModel appointment) async {
    final appointmentRef = _appointments.doc(appointment.id);
    final slotRef = _slots.doc(appointment.slotId);

    await _firestore.runTransaction((transaction) async {
      final appointmentSnapshot = await transaction.get(appointmentRef);
      if (!appointmentSnapshot.exists) return;

      final current = AppointmentModel.fromMap(
        appointmentSnapshot.id,
        appointmentSnapshot.data()!,
      );
      if (current.isCancelled) return;

      // Firestore transactions require all reads before any writes, so the
      // slot is read here, before the appointment update below.
      final slotSnapshot = await transaction.get(slotRef);

      transaction.update(appointmentRef, {'status': 'cancelled'});

      if (slotSnapshot.exists) {
        final slot = TimeSlotModel.fromMap(slotSnapshot.id, slotSnapshot.data()!);
        if (slot.appointmentId == appointment.id) {
          transaction.update(slotRef, {
            'status': 'available',
            'bookedBy': null,
            'appointmentId': null,
          });
        }
      }
    });
  }

  /// Permanently removes a cancelled appointment record (the Delete in CRUD).
  /// Active appointments must be cancelled first so their slot is freed.
  Future<void> deleteAppointment(AppointmentModel appointment) async {
    if (!appointment.isCancelled) {
      throw const AppError(AppErrorKind.cancelFirst);
    }
    await _appointments.doc(appointment.id).delete();
  }

  Future<void> updateAppointmentStatus(
    AppointmentModel appointment,
    String status,
  ) async {
    if (status == 'cancelled') {
      await cancelAppointment(appointment);
      return;
    }
    await _appointments.doc(appointment.id).update({'status': status});
  }

  /// Moves an appointment to a new slot atomically: the new slot is checked
  /// and booked, the appointment is updated, and the old slot is freed.
  Future<void> rescheduleAppointment({
    required AppointmentModel appointment,
    required TimeSlotModel newSlot,
  }) async {
    final appointmentRef = _appointments.doc(appointment.id);
    final oldSlotRef = _slots.doc(appointment.slotId);
    final newSlotRef = _slots.doc(newSlot.id);

    await _firestore.runTransaction((transaction) async {
      final newSlotSnapshot = await transaction.get(newSlotRef);
      if (!newSlotSnapshot.exists) {
        throw const AppError(AppErrorKind.slotMissing);
      }

      final selectedSlot =
          TimeSlotModel.fromMap(newSlotSnapshot.id, newSlotSnapshot.data()!);
      if (!selectedSlot.isAvailable || selectedSlot.isPast) {
        throw const AppError(AppErrorKind.slotUnavailable);
      }

      final appointmentSnapshot = await transaction.get(appointmentRef);
      if (!appointmentSnapshot.exists) {
        throw const AppError(AppErrorKind.appointmentMissing);
      }

      // Firestore transactions require all reads before any writes, so the
      // old slot is read here, before the updates below.
      final oldSlotSnapshot = oldSlotRef.id != newSlotRef.id
          ? await transaction.get(oldSlotRef)
          : null;

      transaction.update(appointmentRef, {
        'slotId': selectedSlot.id,
        'dateTime': Timestamp.fromDate(selectedSlot.startTime),
        'endTime': Timestamp.fromDate(selectedSlot.endTime),
        'isOnline': selectedSlot.isOnline,
        'meetingUrl': selectedSlot.isOnline
            ? (appointment.meetingUrl.isEmpty
                ? newMeetingLink()
                : appointment.meetingUrl)
            : '',
        'approval': AppConstants.approvalPending,
        'status': 'upcoming',
      });
      transaction.update(newSlotRef, {
        'status': 'booked',
        'bookedBy': appointment.patientId,
        'appointmentId': appointment.id,
      });

      if (oldSlotSnapshot != null) {
        if (oldSlotSnapshot.exists) {
          final oldSlot =
              TimeSlotModel.fromMap(oldSlotSnapshot.id, oldSlotSnapshot.data()!);
          if (oldSlot.appointmentId == appointment.id) {
            transaction.update(oldSlotRef, {
              'status': 'available',
              'bookedBy': null,
              'appointmentId': null,
            });
          }
        }
      }
    });
  }
}
