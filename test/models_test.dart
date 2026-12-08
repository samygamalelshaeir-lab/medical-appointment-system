import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/l10n/gen/app_localizations.dart';
import 'package:medical_appointment_system/models/appointment_model.dart';
import 'package:medical_appointment_system/models/doctor_model.dart';
import 'package:medical_appointment_system/models/user_model.dart';
import 'package:medical_appointment_system/utils/constants.dart';
import 'package:medical_appointment_system/utils/validators.dart';

void main() {
  late AppLocalizations l;

  setUpAll(() async {
    l = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('UserModel', () {
    test('serializes and restores the role', () {
      final user = UserModel(
        uid: 'doctor-1',
        name: 'Sara Ahmed',
        email: 'sara@example.com',
        phone: '01000000000',
        role: 'doctor',
        createdAt: DateTime(2026, 12, 4),
      );

      final restored = UserModel.fromMap(user.uid, user.toMap());

      expect(restored.name, 'Sara Ahmed');
      expect(restored.isDoctor, isTrue);
      expect(restored.isPatient, isFalse);
    });
  });

  group('DoctorModel', () {
    test('serializes specialty and consultation fee', () {
      const doctor = DoctorModel(
        uid: 'doctor-1',
        name: 'Sara Ahmed',
        email: 'sara@example.com',
        phone: '01000000000',
        specialty: 'Cardiology',
        consultationFee: 500,
      );

      final restored = DoctorModel.fromMap(doctor.uid, doctor.toMap());

      expect(restored.specialty, 'Cardiology');
      expect(restored.consultationFee, 500);
      expect(restored.isAvailable, isTrue);
    });
  });

  group('AppointmentModel', () {
    test('future non-cancelled appointment is upcoming', () {
      final appointment = AppointmentModel(
        id: 'appointment-1',
        patientId: 'patient-1',
        patientName: 'Nabil',
        doctorId: 'doctor-1',
        doctorName: 'Sara Ahmed',
        specialty: 'Cardiology',
        slotId: 'slot-1',
        dateTime: DateTime.now().add(const Duration(days: 1)),
        endTime: DateTime.now().add(const Duration(days: 1, hours: 1)),
      );

      expect(appointment.isUpcoming, isTrue);
      expect(appointment.isCancelled, isFalse);
      expect(appointment.isPendingApproval, isTrue);
      expect(appointment.needsDoctorDecision, isTrue);
    });

    test('keeps the payment method and the doctor decision', () {
      final appointment = AppointmentModel(
        id: 'appointment-2',
        patientId: 'patient-1',
        patientName: 'Nabil',
        doctorId: 'doctor-1',
        doctorName: 'Sara Ahmed',
        specialty: 'Cardiology',
        slotId: 'slot-1',
        dateTime: DateTime.now().add(const Duration(days: 1)),
        endTime: DateTime.now().add(const Duration(days: 1, hours: 1)),
        paymentMethod: AppConstants.paymentVodafoneCash,
        paymentStatus: AppConstants.paymentStatusDemo,
        approval: AppConstants.approvalAccepted,
        isOnline: true,
        meetingUrl: 'https://meet.jit.si/medapp-test',
      );

      final restored = AppointmentModel.fromMap(
        appointment.id,
        appointment.toMap(),
      );

      expect(restored.hasPayment, isTrue);
      expect(restored.paymentMethod, 'vodafone_cash');
      expect(restored.isAccepted, isTrue);
      expect(restored.isOnline, isTrue);
      expect(restored.meetingUrl, 'https://meet.jit.si/medapp-test');
      expect(
        AppConstants.paymentMethodLabel(restored.paymentMethod),
        'Vodafone Cash',
      );
    });

    test('an older record without an approval counts as accepted', () {
      final restored = AppointmentModel.fromMap('appointment-3', {
        'patientId': 'patient-1',
        'doctorId': 'doctor-1',
        'dateTime': DateTime.now().add(const Duration(days: 2)),
        'endTime': DateTime.now().add(const Duration(days: 2, hours: 1)),
      });

      expect(restored.approval, '');
      expect(restored.isAccepted, isTrue);
      expect(restored.isPendingApproval, isFalse);
    });
  });

  group('Validators', () {
    test('rejects invalid email and short password', () {
      expect(Validators.email('not-an-email', l), isNotNull);
      expect(Validators.password('123', l), isNotNull);
    });

    test('accepts valid email and password', () {
      expect(Validators.email('nabil@example.com', l), isNull);
      expect(Validators.password('secret123', l), isNull);
    });
  });
}
