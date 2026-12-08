import '../l10n/gen/app_localizations.dart';

class Validators {
  static String? requiredField(
    String? value,
    String label,
    AppLocalizations l,
  ) {
    if (value == null || value.trim().isEmpty) {
      return l.fieldRequired(label);
    }
    return null;
  }

  static String? email(String? value, AppLocalizations l) {
    final required = requiredField(value, l.emailLabel, l);
    if (required != null) return required;
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(value!.trim())) {
      return l.invalidEmail;
    }
    return null;
  }

  static String? password(String? value, AppLocalizations l) {
    final required = requiredField(value, l.passwordLabel, l);
    if (required != null) return required;
    if (value!.length < 6) {
      return l.passwordTooShort;
    }
    return null;
  }

  static String? phone(String? value, AppLocalizations l) {
    final required = requiredField(value, l.phoneNumber, l);
    if (required != null) return required;
    final digits = value!.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) {
      return l.invalidPhone;
    }
    return null;
  }

  static String? positiveNumber(
    String? value,
    String label,
    AppLocalizations l,
  ) {
    final required = requiredField(value, label, l);
    if (required != null) return required;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null || parsed < 0) {
      return l.invalidNumber;
    }
    return null;
  }
}
