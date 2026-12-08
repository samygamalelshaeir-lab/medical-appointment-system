/// The clinic a visitor opened the app for.
///
/// A clinic's link looks like `https://<host>/?clinic=<id>`. The id is read
/// once at start-up: it does not change while the app is open.
class EntryLink {
  /// The clinic named in the link, or null for the plain app.
  static String? clinicId;

  /// The shareable link that opens the app as [clinicId].
  static String linkFor(String clinicId) {
    String base = '';
    try {
      final origin = Uri.base.origin;
      if (origin.startsWith('http')) base = origin;
    } catch (_) {
      base = '';
    }
    return '$base/?clinic=$clinicId';
  }

  static void read() {
    try {
      final value = Uri.base.queryParameters['clinic']?.trim() ?? '';
      clinicId = value.isEmpty ? null : value;
    } catch (_) {
      clinicId = null;
    }
  }
}
