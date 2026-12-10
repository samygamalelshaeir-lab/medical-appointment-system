import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/l10n/gen/app_localizations.dart';
import 'package:medical_appointment_system/models/doctor_model.dart';
import 'package:medical_appointment_system/utils/doctor_search.dart';
import 'package:medical_appointment_system/utils/specialty_labels.dart';

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;

  setUpAll(() async {
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  DoctorModel doctor({
    String name = 'Sara Ahmed',
    String specialty = 'Cardiology',
    String clinicName = 'Nile Clinic',
  }) {
    return DoctorModel(
      uid: 'doctor-1',
      name: name,
      email: 'sara@example.com',
      phone: '01000000000',
      specialty: specialty,
      clinicName: clinicName,
    );
  }

  DoctorModel dentistDoctor() => doctor(
        name: 'Omar Fathy',
        specialty: 'Dentistry',
      );

  group('a specialty typed in Arabic finds the doctor', () {
    test('with the article, as the card shows it', () {
      expect(
        DoctorSearch.matchesDoctor('القلب', doctor(), ar),
        isTrue,
      );
    });

    test('without the article', () {
      expect(DoctorSearch.matchesDoctor('قلب', doctor(), ar), isTrue);
    });

    test('with a hamza the stored label does not use', () {
      final dentist = doctor(name: 'Omar Fathy', specialty: 'Dentistry');
      expect(DoctorSearch.matchesDoctor('أسنان', dentist, ar), isTrue);
      expect(DoctorSearch.matchesDoctor('اسنان', dentist, ar), isTrue);
      expect(DoctorSearch.matchesDoctor('الأسنان', dentist, ar), isTrue);
    });

    test('a two-word specialty matches in either order of the words', () {
      final psychiatrist = doctor(
        name: 'Hala Nabil',
        specialty: 'Psychiatry',
      );
      expect(DoctorSearch.matchesDoctor('طب نفسي', psychiatrist, ar), isTrue);
      expect(DoctorSearch.matchesDoctor('الطب النفسي', psychiatrist, ar), isTrue);
    });

    test('the stored English specialty still matches', () {
      expect(DoctorSearch.matchesDoctor('cardiology', doctor(), en), isTrue);
      expect(DoctorSearch.matchesDoctor('Cardio', doctor(), ar), isTrue);
    });

    test('the Arabic word finds the doctor while the screen is in English', () {
      expect(DoctorSearch.matchesDoctor('قلب', doctor(), en), isTrue);
      expect(DoctorSearch.matchesDoctor('القلب', doctor(), en), isTrue);
      expect(
        DoctorSearch.matchesDoctor('أسنان', dentistDoctor(), en),
        isTrue,
      );
    });

    test('the English word finds the doctor while the screen is in Arabic', () {
      expect(DoctorSearch.matchesDoctor('cardiology', doctor(), ar), isTrue);
      expect(DoctorSearch.matchesDoctor('dentistry', dentistDoctor(), ar), isTrue);
    });

    test('every specialty in the app is found by its Arabic label', () {
      for (final specialty in [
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
      ]) {
        final label = specialtyLabel(specialty, ar);
        expect(
          DoctorSearch.matchesDoctor(label, doctor(specialty: specialty), ar),
          isTrue,
          reason: 'the label $label did not find $specialty',
        );
      }
    });
  });

  group('name and clinic search work as before', () {
    test('a full name matches', () {
      expect(DoctorSearch.matchesDoctor('Sara Ahmed', doctor(), ar), isTrue);
    });

    test('part of a name matches', () {
      expect(DoctorSearch.matchesDoctor('sara', doctor(), ar), isTrue);
      expect(DoctorSearch.matchesDoctor('احمد', doctor(name: 'سارة أحمد'), ar),
          isTrue);
    });

    test('a clinic name matches', () {
      expect(DoctorSearch.matchesDoctor('nile', doctor(), ar), isTrue);
      expect(
        DoctorSearch.matchesDoctor('عيادة النيل', doctor(clinicName: 'عيادة النيل'), ar),
        isTrue,
      );
    });

    test('an empty query keeps every doctor', () {
      expect(DoctorSearch.matchesDoctor('', doctor(), ar), isTrue);
      expect(DoctorSearch.matchesDoctor('   ', doctor(), ar), isTrue);
    });
  });

  group('a query that matches nothing', () {
    test('a word about no doctor comes back empty', () {
      expect(DoctorSearch.matchesDoctor('جلدية', doctor(), ar), isFalse);
      expect(DoctorSearch.matchesDoctor('zzz', doctor(), ar), isFalse);
    });

    test('a second word that matches nothing stops the match', () {
      expect(DoctorSearch.matchesDoctor('قلب ززز', doctor(), ar), isFalse);
    });
  });
}
