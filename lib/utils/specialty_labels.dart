import '../l10n/gen/app_localizations.dart';

/// The specialty is stored in Firestore as the English value from
/// `AppConstants.specialties`, so it stays stable. This maps it to the label
/// in the language the user is reading.
String specialtyLabel(String stored, AppLocalizations l) {
  switch (stored) {
    case 'General Medicine':
      return l.specialtyGeneral;
    case 'Cardiology':
      return l.specialtyCardiology;
    case 'Dermatology':
      return l.specialtyDermatology;
    case 'Pediatrics':
      return l.specialtyPediatrics;
    case 'Orthopedics':
      return l.specialtyOrthopedics;
    case 'Neurology':
      return l.specialtyNeurology;
    case 'Ophthalmology':
      return l.specialtyOphthalmology;
    case 'Dentistry':
      return l.specialtyDentistry;
    case 'Gynecology':
      return l.specialtyGynecology;
    case 'Psychiatry':
      return l.specialtyPsychiatry;
    default:
      return stored;
  }
}
