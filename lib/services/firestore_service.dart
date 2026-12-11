import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/appointment_model.dart';
import '../models/clinic_model.dart';
import '../models/doctor_model.dart';
import '../models/patient_notification_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../models/waiting_entry_model.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';
import '../utils/meeting_link.dart';
import '../utils/subscription.dart';
import '../utils/turn_queue.dart';
import '../utils/waiting_offer.dart';

class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// True when this account is listed in the admins collection. Admin
  /// screens and the owner-only rules both hang off this document.
  Future<bool> isAdmin(String uid) async {
    final doc = await _firestore
        .collection(AppConstants.adminsCollection)
        .doc(uid)
        .get();
    return doc.exists;
  }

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
  // Waiting list
  // ---------------------------------------------------------------------------

  CollectionReference<Map<String, dynamic>> get _waiting =>
      _firestore.collection(AppConstants.waitingListCollection);

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection(AppConstants.notificationsCollection);

  /// The patient's own places in doctors' waiting lists, newest first.
  Stream<List<WaitingEntryModel>> myWaitingEntries(String patientId) {
    return _waiting
        .where('patientId', isEqualTo: patientId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WaitingEntryModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  /// The doctor's line: everyone in it, in the order they joined, including
  /// the entries that have already been answered.
  Stream<List<WaitingEntryModel>> doctorWaitingList(String doctorId) {
    return _waiting
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('createdAt')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WaitingEntryModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  /// Puts the patient at the end of the doctor's waiting list.
  Future<String> joinWaitingList({
    required UserModel patient,
    required DoctorModel doctor,
  }) async {
    final existing = await _waiting
        .where('patientId', isEqualTo: patient.uid)
        .where('doctorId', isEqualTo: doctor.uid)
        .get();
    final alreadyIn = existing.docs.any((doc) {
      final status = doc.data()['status'] as String? ?? '';
      return status == AppConstants.waitingStatusWaiting ||
          status == AppConstants.waitingStatusOffered;
    });
    if (alreadyIn) throw const AppError(AppErrorKind.alreadyWaiting);

    final entry = WaitingEntryModel(
      id: '',
      clinicId: doctor.clinicId,
      doctorId: doctor.uid,
      doctorName: doctor.name,
      specialty: doctor.specialty,
      patientId: patient.uid,
      patientName: patient.name,
      patientPhone: patient.phone,
    );
    final ref = await _waiting.add(entry.toMap());
    return ref.id;
  }

  Future<void> leaveWaitingList(WaitingEntryModel entry) async {
    await _waiting
        .doc(entry.id)
        .update({'status': AppConstants.waitingStatusCancelled});
  }

  /// Offers a just-freed [slot] to the first patient waiting for [doctorId],
  /// with a deadline to answer it.
  ///
  /// The slot stays free while the offer is open, so a patient who books it
  /// first still wins: the booking itself is the transaction that decides.
  /// Does nothing when nobody is waiting, or when the slot starts too soon for
  /// an offer to be worth making.
  Future<void> offerFreedSlot({
    required String doctorId,
    required TimeSlotModel slot,
  }) async {
    final expiresAt = WaitingOffer.expiryFor(
      now: DateTime.now(),
      slotStart: slot.startTime,
    );
    if (expiresAt == null) return;

    final snapshot = await _waiting
        .where('doctorId', isEqualTo: doctorId)
        .where('status', isEqualTo: AppConstants.waitingStatusWaiting)
        .orderBy('createdAt')
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return;

    final doc = snapshot.docs.first;
    final entry = WaitingEntryModel.fromMap(doc.id, doc.data());
    final offered = await _writeOffer(
      entry: entry,
      slot: slot,
      expiresAt: expiresAt,
    );
    if (!offered) return;

    await _notifications.add(
      PatientNotificationModel(
        id: '',
        patientId: entry.patientId,
        kind: AppConstants.notificationSlotOffer,
        doctorId: entry.doctorId,
        doctorName: entry.doctorName,
        slotId: slot.id,
        waitingEntryId: entry.id,
        startAt: slot.startTime,
        expiresAt: expiresAt,
      ).toMap(),
    );
  }

  /// Writes the offer onto [entry], unless it left the line in the meantime.
  Future<bool> _writeOffer({
    required WaitingEntryModel entry,
    required TimeSlotModel slot,
    required DateTime expiresAt,
  }) {
    final ref = _waiting.doc(entry.id);
    return _firestore.runTransaction((transaction) async {
      final current = await transaction.get(ref);
      if (!current.exists) return false;
      final status = current.data()!['status'] as String? ?? '';
      if (status != AppConstants.waitingStatusWaiting) return false;
      transaction.update(ref, {
        'status': AppConstants.waitingStatusOffered,
        'offerSlotId': slot.id,
        'offerStart': Timestamp.fromDate(slot.startTime),
        'offerEnd': Timestamp.fromDate(slot.endTime),
        'offeredAt': FieldValue.serverTimestamp(),
        'offerExpiresAt': Timestamp.fromDate(expiresAt),
      });
      return true;
    });
  }

  /// Books the offered slot for the waiting patient and closes the entry.
  Future<String> acceptWaitingOffer({
    required UserModel patient,
    required DoctorModel doctor,
    required TimeSlotModel slot,
    required WaitingEntryModel entry,
  }) async {
    final appointmentId = await bookAppointment(
      patient: patient,
      doctor: doctor,
      slot: slot,
      reason: '',
      paymentMethod: AppConstants.paymentCashAtClinic,
      source: AppConstants.appointmentSourceWaitingList,
    );
    await _waiting.doc(entry.id).update({
      'status': AppConstants.waitingStatusBooked,
      'appointmentId': appointmentId,
    });
    return appointmentId;
  }

  /// Takes the offer held by [entry]: books the slot the offer names.
  ///
  /// An offer answered after its deadline is closed instead, and the slot moves
  /// on to the next patient in line.
  Future<String> acceptWaitingOfferById({
    required UserModel patient,
    required WaitingEntryModel entry,
  }) async {
    if (entry.offerSlotId.isEmpty) {
      throw const AppError(AppErrorKind.slotMissing);
    }
    if (WaitingOffer.hasLapsed(entry, DateTime.now())) {
      await _closeOffer(entry, AppConstants.waitingStatusExpired);
      throw const AppError(AppErrorKind.offerExpired);
    }
    final doctorDoc = await _firestore
        .collection(AppConstants.doctorsCollection)
        .doc(entry.doctorId)
        .get();
    if (!doctorDoc.exists) throw const AppError(AppErrorKind.notFound);
    final slotDoc = await _slots.doc(entry.offerSlotId).get();
    if (!slotDoc.exists) throw const AppError(AppErrorKind.slotMissing);

    return acceptWaitingOffer(
      patient: patient,
      doctor: DoctorModel.fromMap(doctorDoc.id, doctorDoc.data()!),
      slot: TimeSlotModel.fromMap(slotDoc.id, slotDoc.data()!),
      entry: entry,
    );
  }

  /// Passes on an offer, whether the patient said no or the clinic moved the
  /// slot to the next person. The slot goes to the next patient in line.
  Future<void> declineWaitingOffer(WaitingEntryModel entry) {
    return _closeOffer(entry, AppConstants.waitingStatusDeclined);
  }

  /// Closes every offer of [doctorId] whose deadline has passed and passes each
  /// freed slot on to the next patient in line. Returns how many lapsed.
  ///
  /// The app runs on the patients' and the clinic's own phones and has no
  /// server of its own, so the clinic's dashboard sweeps while it is open, and
  /// an offer answered too late is closed by the answer itself.
  Future<int> expireDueOffers(String doctorId) async {
    final snapshot = await _waiting
        .where('doctorId', isEqualTo: doctorId)
        .where('status', isEqualTo: AppConstants.waitingStatusOffered)
        .get();
    final now = DateTime.now();
    var lapsed = 0;
    for (final doc in snapshot.docs) {
      final entry = WaitingEntryModel.fromMap(doc.id, doc.data());
      if (!WaitingOffer.hasLapsed(entry, now)) continue;
      await _closeOffer(entry, AppConstants.waitingStatusExpired);
      lapsed++;
    }
    return lapsed;
  }

  /// Closes [entry]'s open offer as [status] and gives the slot to the next
  /// patient in line. An entry that is no longer offered is left alone.
  Future<void> _closeOffer(WaitingEntryModel entry, String status) async {
    final ref = _waiting.doc(entry.id);
    final closed = await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(ref);
      if (!current.exists) return false;
      final currentStatus = current.data()!['status'] as String? ?? '';
      if (currentStatus != AppConstants.waitingStatusOffered) return false;
      transaction.update(ref, {'status': status});
      return true;
    });
    if (!closed) return;
    await _offerIfFree(doctorId: entry.doctorId, slotId: entry.offerSlotId);
  }

  /// The clinic's override: the offer is taken back, the patient keeps their
  /// place in line, and the slot stays open for anyone to book.
  Future<void> withdrawOffer(WaitingEntryModel entry) async {
    await _waiting.doc(entry.id).update({
      'status': AppConstants.waitingStatusWaiting,
      'offerSlotId': '',
      'offerStart': null,
      'offerEnd': null,
      'offeredAt': null,
      'offerExpiresAt': null,
    });
  }

  /// The messages the patient has received, newest first.
  Stream<List<PatientNotificationModel>> patientNotifications(
    String patientId,
  ) {
    return _notifications
        .where('patientId', isEqualTo: patientId)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PatientNotificationModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _notifications.doc(notificationId).update({'read': true});
  }

  // ---------------------------------------------------------------------------
  // Turn times
  // ---------------------------------------------------------------------------

  /// The doctor's profile, read once. A patient's turn time needs the delay the
  /// doctor recorded for the day.
  Future<DoctorModel?> doctorOnce(String doctorId) async {
    final doc = await _doctors.doc(doctorId).get();
    if (!doc.exists) return null;
    return DoctorModel.fromMap(doc.id, doc.data()!);
  }

  /// Every slot of [doctorId] on [day], booked or free, in time order.
  Future<List<TimeSlotModel>> slotsForDoctorDay(
    String doctorId,
    DateTime day,
  ) async {
    final start = dayOf(day);
    final end = start.add(const Duration(days: 1));
    final snapshot = await _slots
        .where('doctorId', isEqualTo: doctorId)
        .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('startTime', isLessThan: Timestamp.fromDate(end))
        .orderBy('startTime')
        .get();
    return snapshot.docs
        .map((doc) => TimeSlotModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  /// The first free slot the doctor still has ahead of them, or null.
  Future<TimeSlotModel?> nextFreeSlot(String doctorId) async {
    final snapshot = await _slots
        .where('doctorId', isEqualTo: doctorId)
        .where('status', isEqualTo: 'available')
        .orderBy('startTime')
        .get();
    for (final doc in snapshot.docs) {
      final slot = TimeSlotModel.fromMap(doc.id, doc.data());
      if (slot.isPast) continue;
      return slot;
    }
    return null;
  }

  /// Approves an urgent request: the patient moves to the doctor's next free
  /// slot, the visit is marked urgent on both sides, and the decision is
  /// written down with who made it and when.
  ///
  /// Returns false when the doctor has no free slot to move the patient to.
  Future<bool> approveUrgent({
    required AppointmentModel appointment,
    required DoctorModel doctor,
  }) async {
    final next = await nextFreeSlot(doctor.uid);
    if (next == null) return false;

    final appointmentRef = _appointments.doc(appointment.id);
    final slotRef = _slots.doc(next.id);
    final oldSlotRef = _slots.doc(appointment.slotId);

    await _firestore.runTransaction((transaction) async {
      final appointmentSnapshot = await transaction.get(appointmentRef);
      if (!appointmentSnapshot.exists) {
        throw const AppError(AppErrorKind.appointmentMissing);
      }
      final slotSnapshot = await transaction.get(slotRef);
      if (!slotSnapshot.exists) {
        throw const AppError(AppErrorKind.slotMissing);
      }
      final current = TimeSlotModel.fromMap(slotSnapshot.id, slotSnapshot.data()!);
      if (!current.isAvailable) {
        throw const AppError(AppErrorKind.slotUnavailable);
      }

      // Firestore transactions require all reads before any writes, so the
      // patient's previous slot is read here, before the updates below.
      final oldSlotSnapshot = oldSlotRef.id != slotRef.id
          ? await transaction.get(oldSlotRef)
          : null;

      transaction.update(slotRef, {
        'status': 'booked',
        'bookedBy': appointment.patientId,
        'appointmentId': appointment.id,
      });
      transaction.update(appointmentRef, {
        'slotId': current.id,
        'dateTime': Timestamp.fromDate(current.startTime),
        'endTime': Timestamp.fromDate(current.endTime),
        'isOnline': current.isOnline,
        'urgentStatus': 'approved',
        'urgentDecidedBy': doctor.name,
        'urgentDecidedAt': Timestamp.fromDate(DateTime.now()),
        'approval': AppConstants.approvalAccepted,
        'status': 'upcoming',
      });

      if (oldSlotSnapshot != null && oldSlotSnapshot.exists) {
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
    });

    await _offerIfFree(doctorId: doctor.uid, slotId: appointment.slotId);
    await syncQueuePositions(doctorId: doctor.uid, day: next.startTime);
    await notifyTurnTimes(
      doctorId: doctor.uid,
      day: next.startTime,
      delayMinutes: delayForDay(
        delayDate: doctor.delayDate,
        delayMinutes: doctor.delayMinutes,
        day: next.startTime,
      ),
    );

    final day = dayKey(next.startTime);
    final used = doctor.urgentDate == day ? doctor.urgentUsed : 0;
    await _doctors.doc(doctor.uid).update({
      'urgentUsed': used + 1,
      'urgentDate': day,
    });
    return true;
  }

  /// Declines an urgent request. The booking stays as it was; only the urgent
  /// flag is answered, and the answer is recorded.
  Future<void> declineUrgent({
    required AppointmentModel appointment,
    required DoctorModel doctor,
  }) async {
    await _appointments.doc(appointment.id).update({
      'urgentStatus': 'declined',
      'urgentDecidedBy': doctor.name,
      'urgentDecidedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  /// Numbers the doctor's patients for [day] so each one can see their place.
  ///
  /// The doctor's app is the only side that can see the whole queue: a booked
  /// slot is private to its own patient, so the patient's phone cannot count
  /// the line for itself. Runs on the dashboard and on every change.
  Future<int> syncQueuePositions({
    required String doctorId,
    required DateTime day,
  }) async {
    final start = dayOf(day);
    final end = start.add(const Duration(days: 1));
    final snapshot = await _appointments
        .where('doctorId', isEqualTo: doctorId)
        .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('dateTime', isLessThan: Timestamp.fromDate(end))
        .orderBy('dateTime', descending: true)
        .get();
    final active = snapshot.docs
        .map((doc) => AppointmentModel.fromMap(doc.id, doc.data()))
        .where((appointment) =>
            appointment.status == 'upcoming' && !appointment.isRejected)
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    for (var i = 0; i < active.length; i++) {
      final appointment = active[i];
      if (appointment.position == i + 1) continue;
      await _appointments.doc(appointment.id).update({'position': i + 1});
    }
    return active.length;
  }

  /// Records that the doctor is [minutes] late today and tells every patient
  /// still to be seen their new turn time. Returns how many patients were told.
  ///
  /// The delay is kept per day on the doctor's profile, so every screen can
  /// work out the same turn times, and a delay recorded yesterday does not
  /// move today's queue.
  Future<int> recordDelay({
    required DoctorModel doctor,
    required int minutes,
  }) async {
    final now = DateTime.now();
    final today = dayKey(now);
    final running = doctor.delayDate == today ? doctor.delayMinutes : 0;
    final total = running + minutes;
    await _doctors.doc(doctor.uid).update({
      'delayMinutes': total,
      'delayDate': today,
    });
    await syncQueuePositions(doctorId: doctor.uid, day: now);
    return notifyTurnTimes(
      doctorId: doctor.uid,
      day: now,
      delayMinutes: total,
    );
  }

  /// Writes one message per patient still to be seen on [day], carrying their
  /// new turn time and their place in the queue.
  ///
  /// The document id is fixed per appointment and delay, so running this twice
  /// for the same change leaves one message, while a further delay writes a new
  /// one. Patients whose turn has already passed are not told again.
  Future<int> notifyTurnTimes({
    required String doctorId,
    required DateTime day,
    required int delayMinutes,
  }) async {
    final start = dayOf(day);
    final end = start.add(const Duration(days: 1));
    final snapshot = await _appointments
        .where('doctorId', isEqualTo: doctorId)
        .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('dateTime', isLessThan: Timestamp.fromDate(end))
        .orderBy('dateTime', descending: true)
        .get();
    final appointments = snapshot.docs
        .map((doc) => AppointmentModel.fromMap(doc.id, doc.data()))
        .where((appointment) =>
            appointment.status == 'upcoming' && !appointment.isRejected)
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    if (appointments.isEmpty) return 0;

    final now = DateTime.now();
    var told = 0;
    var position = 0;

    for (final appointment in appointments) {
      position++;
      final turnTime = appointment.dateTime.add(Duration(minutes: delayMinutes));
      if (!turnTime.isAfter(now)) continue;

      await _notifications.doc('${appointment.id}_turn_$delayMinutes').set(
            PatientNotificationModel(
              id: '',
              patientId: appointment.patientId,
              kind: AppConstants.notificationTurnTime,
              doctorId: doctorId,
              doctorName: appointment.doctorName,
              appointmentId: appointment.id,
              startAt: turnTime,
              position: position,
            ).toMap(),
          );
      told++;
    }
    return told;
  }

  /// Offers a freed slot to the waiting list, without letting a failure there
  /// undo the cancellation that freed it.
  Future<void> _offerIfFree({
    required String doctorId,
    required String slotId,
  }) async {
    try {
      final slotDoc = await _slots.doc(slotId).get();
      if (!slotDoc.exists) return;
      final slot = TimeSlotModel.fromMap(slotDoc.id, slotDoc.data()!);
      if (!slot.isAvailable || slot.isPast) return;
      await offerFreedSlot(doctorId: doctorId, slot: slot);
    } catch (_) {
      // The cancellation already stands; the slot simply stays open.
    }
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

  /// One clinic, read once. The booking gate uses it to read the end date
  /// before it lets a patient through.
  Future<ClinicModel?> clinicOnce(String clinicId) async {
    if (clinicId.isEmpty) return null;
    final snapshot = await _clinics.doc(clinicId).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return ClinicModel.fromMap(snapshot.id, data);
  }

  /// Adds a clinic and returns its id, which is what the clinic's link uses.
  ///
  /// A new clinic starts with one paid month, so a clinic the owner sets up is
  /// never left running without an end date. From there the admin screen
  /// extends it or stops it.
  Future<String> createClinic(ClinicModel clinic) async {
    final now = DateTime.now();
    final ref = await _clinics.add({
      ...clinic.toMap(),
      'subscriptionStartedAt': Timestamp.fromDate(now),
      'subscriptionEndsAt': Timestamp.fromDate(
        ClinicSubscription.endsAtFor(now),
      ),
    });
    return ref.id;
  }

  /// Gives a clinic one more paid month and returns the new end date.
  ///
  /// A clinic that still has days left keeps them, so renewing early never
  /// costs it a day; a clinic that ran out starts again from today. Only an
  /// admin can write these two fields, and the security rules say so.
  Future<DateTime> renewClinicSubscription(ClinicModel clinic) async {
    final now = DateTime.now();
    final start = ClinicSubscription.renewalStart(
      now: now,
      currentEnd: clinic.subscriptionEndsAt,
    );
    final end = ClinicSubscription.endsAtFor(start);
    await _clinics.doc(clinic.id).set({
      'subscriptionStartedAt': Timestamp.fromDate(start),
      'subscriptionEndsAt': Timestamp.fromDate(end),
    }, SetOptions(merge: true));
    return end;
  }

  /// Stops a clinic's subscription now.
  ///
  /// Nothing is deleted. The end date moves into the past, so booking stops
  /// while the clinic's doctors, slots, appointments and details stay exactly
  /// as they were, and the same screen switches it back on.
  Future<void> endClinicSubscription(String clinicId) async {
    final now = DateTime.now();
    await _clinics.doc(clinicId).set({
      'subscriptionEndsAt': Timestamp.fromDate(
        now.subtract(const Duration(minutes: 1)),
      ),
    }, SetOptions(merge: true));
  }

  /// Throws [AppErrorKind.subscriptionEnded] when the doctor's clinic has no
  /// paid time left. The same check runs in the security rules, so a client
  /// that skips this call still cannot write a booking.
  Future<void> ensureClinicOpen(DoctorModel doctor) async {
    if (doctor.clinicId.isEmpty) return;
    final clinic = await clinicOnce(doctor.clinicId);
    if (clinic == null) return;
    if (!clinic.isOpenAt(DateTime.now())) {
      throw const AppError(AppErrorKind.subscriptionEnded);
    }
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
    String source = AppConstants.appointmentSourceBooking,
    bool urgent = false,
    String urgentReason = '',
    bool? online,
  }) async {
    // A clinic outside its paid month takes no new bookings. A clinic with no
    // end date recorded predates subscriptions and is left alone.
    await ensureClinicOpen(doctor);

    final slotRef = _slots.doc(slot.id);
    final appointmentRef = _appointments.doc();
    // The patient may ask for an online consultation on a clinic slot. The
    // slot keeps its own type; only the appointment records the mode.
    final onlineVisit = online ?? slot.isOnline;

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
        patientPhone: patient.phone,
        doctorId: doctor.uid,
        doctorName: doctor.name,
        specialty: doctor.specialty,
        slotId: currentSlot.id,
        dateTime: currentSlot.startTime,
        endTime: currentSlot.endTime,
        reason: reason.trim(),
        paymentMethod: paymentMethod,
        fee: urgent ? doctor.effectiveUrgentFee : doctor.consultationFee,
        paymentStatus: AppConstants.paymentStatusDemo,
        approval: AppConstants.approvalPending,
        isOnline: onlineVisit,
        meetingUrl: onlineVisit ? newMeetingLink() : '',
        status: 'upcoming',
        source: source,
        urgent: urgent,
        urgentReason: urgentReason.trim(),
        urgentStatus: urgent ? 'pending' : '',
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

    await _offerIfFree(doctorId: appointment.doctorId, slotId: appointment.slotId);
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

    await _offerIfFree(doctorId: appointment.doctorId, slotId: appointment.slotId);
  }

  /// Records that the patient did not turn up, frees the slot and offers it to
  /// the waiting list.
  Future<void> markNoShow(AppointmentModel appointment) async {
    final appointmentRef = _appointments.doc(appointment.id);
    final slotRef = _slots.doc(appointment.slotId);

    await _firestore.runTransaction((transaction) async {
      final appointmentSnapshot = await transaction.get(appointmentRef);
      if (!appointmentSnapshot.exists) return;
      final slotSnapshot = await transaction.get(slotRef);

      transaction.update(appointmentRef, {
        'status': 'cancelled',
        'noShow': true,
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

    await _offerIfFree(doctorId: appointment.doctorId, slotId: appointment.slotId);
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
