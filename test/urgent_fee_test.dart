import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/l10n/gen/app_localizations.dart';
import 'package:medical_appointment_system/models/appointment_model.dart';
import 'package:medical_appointment_system/models/doctor_model.dart';

void main() {
  DoctorModel doctor({double normal = 300, double urgent = 0}) => DoctorModel(
        uid: 'd1',
        name: 'Dr Fee Test',
        email: 'fee.test.doctor@example.com',
        phone: '01000000009',
        specialty: 'Cardiology',
        clinicId: 'nile-care-clinic',
        clinicName: 'Nile Care Clinic',
        clinicAddress: 'Cairo',
        consultationFee: normal,
        urgentConsultationFee: urgent,
      );

  test('an empty urgent fee charges double the normal fee', () {
    expect(doctor(normal: 300).effectiveUrgentFee, 600);
    expect(doctor(normal: 250).effectiveUrgentFee, 500);
    expect(doctor(normal: 0).effectiveUrgentFee, 0);
  });

  test('a doctor who sets an urgent fee keeps it', () {
    expect(doctor(normal: 300, urgent: 450).effectiveUrgentFee, 450);
  });

  test('the booking records the fee that applied, normal or urgent', () {
    AppointmentModel book(DoctorModel d, {required bool urgent}) =>
        AppointmentModel(
          id: 'a1',
          patientId: 'p1',
          patientName: 'Fee Test Patient',
          doctorId: d.uid,
          doctorName: d.name,
          specialty: d.specialty,
          slotId: 's1',
          dateTime: DateTime(2026, 12, 10, 10),
          endTime: DateTime(2026, 12, 10, 10, 30),
          fee: urgent ? d.effectiveUrgentFee : d.consultationFee,
          urgent: urgent,
        );

    final d = doctor(normal: 300);
    expect(book(d, urgent: false).fee, 300);
    expect(book(d, urgent: true).fee, 600);
    expect(book(doctor(normal: 300, urgent: 450), urgent: true).fee, 450);
  });

  test('the fee row reads the same in English and Arabic', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    expect(en.feeAmount('600'), contains('600'));
    expect(ar.feeAmount('600'), contains('600'));
    expect(en.urgentConsultationFee, isNotEmpty);
    expect(ar.urgentConsultationFee, isNotEmpty);
    expect(en.urgentFeeHint, isNotEmpty);
    expect(ar.urgentFeeHint, isNotEmpty);
  });
}
