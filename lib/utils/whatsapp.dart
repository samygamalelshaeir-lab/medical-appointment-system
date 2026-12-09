/// One-tap WhatsApp confirmation.
///
/// The app never sends anything itself. It builds a `wa.me` link with the
/// message already written, and the doctor or the secretary taps send from
/// their own WhatsApp. That keeps the clinic's own number on the message and
/// needs no business account, template approval or per-message spend.
class WhatsAppConfirmation {
  const WhatsAppConfirmation._();

  static const List<String> _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// The number in the form wa.me wants: country code first, digits only.
  ///
  /// Accepts what an Egyptian patient types on their profile: `01012345678`,
  /// `+20 101 234 5678`, `00201012345678`, `201012345678`, or the same number
  /// with spaces, dashes or brackets. Returns null when there is nothing
  /// usable, so the caller can hide the button instead of opening a dead link.
  static String? normalise(String? raw) {
    if (raw == null) return null;

    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;

    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    }

    if (digits.startsWith('20')) {
      // Already international, but drop a leading zero after the country code.
      final rest = digits.substring(2);
      if (rest.startsWith('0')) {
        digits = '20${rest.substring(1)}';
      }
    } else if (digits.startsWith('0')) {
      digits = '20${digits.substring(1)}';
    } else if (digits.length == 10) {
      // A local number typed without its leading zero.
      digits = '20$digits';
    }

    // Egypt: 20 followed by a 10 digit subscriber number.
    if (!digits.startsWith('20') || digits.length != 12) return null;
    return digits;
  }

  /// The Arabic confirmation the clinic sends the patient.
  static String message({
    required String doctorName,
    required DateTime when,
    int position = 0,
    double fee = 0,
  }) {
    final day = _weekdays[(when.weekday - 1).clamp(0, 6)];
    final date = '${when.day} ${_months[when.month - 1]} ${when.year}';
    final hour = when.hour % 12 == 0 ? 12 : when.hour % 12;
    final minute = when.minute.toString().padLeft(2, '0');
    final period = when.hour < 12 ? 'ص' : 'م';

    final lines = <String>[
      'تأكيد موعد',
      'الطبيب: د. $doctorName',
      'اليوم: $day',
      'التاريخ: $date',
      'الوقت: $hour:$minute $period',
      if (position > 0) 'دورك: $position',
      if (fee > 0) 'الرسوم: ${_money(fee)} جنيه',
      'لو محتاج تأجيل الموعد كلمنا على نفس الرقم.',
    ];
    return lines.join('\n');
  }

  /// The `wa.me` link, or null when the number cannot be used.
  static Uri? link({
    required String? phone,
    required String doctorName,
    required DateTime when,
    int position = 0,
    double fee = 0,
  }) {
    final number = normalise(phone);
    if (number == null) return null;

    return Uri.https('wa.me', '/$number', {
      'text': message(
        doctorName: doctorName,
        when: when,
        position: position,
        fee: fee,
      ),
    });
  }

  static String _money(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2);
  }
}
