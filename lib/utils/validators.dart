class Validators {
  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    return null;
  }

  static String? email(String? value) {
    final required = requiredField(value, 'Email');
    if (required != null) return required;
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(value!.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    final required = requiredField(value, 'Password');
    if (required != null) return required;
    if (value!.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? phone(String? value) {
    final required = requiredField(value, 'Phone number');
    if (required != null) return required;
    final digits = value!.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) {
      return 'Enter a valid phone number.';
    }
    return null;
  }

  static String? positiveNumber(String? value, String label) {
    final required = requiredField(value, label);
    if (required != null) return required;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null || parsed < 0) {
      return 'Enter a valid non-negative number.';
    }
    return null;
  }
}
