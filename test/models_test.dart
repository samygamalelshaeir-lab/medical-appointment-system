import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/models/appointment_model.dart';
import 'package:medical_appointment_system/models/doctor_model.dart';
import 'package:medical_appointment_system/models/user_model.dart';
import 'package:medical_appointment_system/utils/validators.dart';

void main() {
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
    });
  });

  group('Validators', () {
    test('rejects invalid email and short password', () {
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.password('123'), isNotNull);
    });

    test('accepts valid email and password', () {
      expect(Validators.email('nabil@example.com'), isNull);
      expect(Validators.password('secret123'), isNull);
    });
  });
}
