import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/appointment_model.dart';
import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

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

  Stream<List<DoctorModel>> doctorsStream() {
    return _doctors.orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => DoctorModel.fromMap(doc.id, doc.data()))
          .toList();
    });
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
  // Availability slots
  // ---------------------------------------------------------------------------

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
  }) async {
    if (!endTime.isAfter(startTime)) {
      throw Exception('The end time must be after the start time.');
    }
    if (startTime.isBefore(DateTime.now())) {
      throw Exception('You cannot create a time slot in the past.');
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
      throw Exception('This slot overlaps an existing slot on the same day.');
    }

    final slot = TimeSlotModel(
      id: '',
      doctorId: doctorId,
      startTime: startTime,
      endTime: endTime,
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
        throw Exception('A booked slot cannot be deleted. Cancel the appointment first.');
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
  Future<String> bookAppointment({
    required UserModel patient,
    required DoctorModel doctor,
    required TimeSlotModel slot,
    required String reason,
  }) async {
    final slotRef = _slots.doc(slot.id);
    final appointmentRef = _appointments.doc();

    await _firestore.runTransaction((transaction) async {
      final slotSnapshot = await transaction.get(slotRef);
      if (!slotSnapshot.exists) {
        throw Exception('This time slot no longer exists.');
      }

      final currentSlot =
          TimeSlotModel.fromMap(slotSnapshot.id, slotSnapshot.data()!);
      if (!currentSlot.isAvailable || currentSlot.isPast) {
        throw Exception(
          'This time slot is no longer available. Please choose another slot.',
        );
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
      throw Exception('Cancel the appointment before deleting it.');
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
        throw Exception('The selected time slot no longer exists.');
      }

      final selectedSlot =
          TimeSlotModel.fromMap(newSlotSnapshot.id, newSlotSnapshot.data()!);
      if (!selectedSlot.isAvailable || selectedSlot.isPast) {
        throw Exception(
          'This time slot is no longer available. Please choose another slot.',
        );
      }

      final appointmentSnapshot = await transaction.get(appointmentRef);
      if (!appointmentSnapshot.exists) {
        throw Exception('This appointment no longer exists.');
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
