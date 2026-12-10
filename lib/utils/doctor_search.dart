import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import 'specialty_labels.dart';

/// The search behind the doctors list.
///
/// The field promises a search by name, specialty, or clinic. A specialty is
/// stored in English ("Cardiology"), while a patient types the Arabic label
/// they read on the card ("القلب"), sometimes without the article ("قلب") and
/// sometimes with a different hamza ("أسنان" or "اسنان"). So the query and the
/// text it is compared with are both normalized first, and a word matches
/// whether or not it carries the Arabic article.
class DoctorSearch {
  const DoctorSearch._();

  /// Letters that are written more than one way, folded into one form:
  /// the alef with a hamza becomes a bare alef, alef maqsura becomes yeh,
  /// teh marbuta becomes heh, and the marks and the tatweel are dropped.
  static String normalize(String text) {
    var out = text.trim().toLowerCase();
    out = out.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
    out = out.replaceAll(RegExp('[\u0623\u0625\u0622\u0671]'), '\u0627');
    out = out.replaceAll('\u0649', '\u064A');
    out = out.replaceAll('\u0629', '\u0647');
    out = out.replaceAll('\u0624', '\u0648');
    out = out.replaceAll('\u0626', '\u064A');
    return out.replaceAll(RegExp(r'\s+'), ' ');
  }

  /// True when [query] matches any of [fields]. An empty query matches
  /// everything, and every word of a longer query has to be found.
  static bool matches(String query, Iterable<String> fields) {
    final wanted = normalize(query);
    if (wanted.isEmpty) {
      return true;
    }
    final haystack = normalize(
      fields.where((field) => field.isNotEmpty).join(' '),
    );
    if (haystack.contains(wanted)) {
      return true;
    }
    return wanted
        .split(' ')
        .where((word) => word.isNotEmpty)
        .every((word) => _wordIn(word, haystack));
  }

  /// True when [query] matches [doctor] by name, specialty, or clinic. The
  /// specialty is looked at as it is stored and as it is labelled in every
  /// language the app speaks, because a patient may type the Arabic word while
  /// the screen is in English.
  static bool matchesDoctor(
    String query,
    DoctorModel doctor,
    AppLocalizations l,
  ) {
    return matches(query, [
      doctor.name,
      doctor.clinicName,
      doctor.specialty,
      ..._labelsOf(doctor.specialty, l),
    ]);
  }

  static List<String> _labelsOf(String specialty, AppLocalizations current) {
    final labels = <String>{specialtyLabel(specialty, current)};
    for (final locale in AppLocalizations.supportedLocales) {
      labels.add(specialtyLabel(specialty, lookupAppLocalizations(locale)));
    }
    return labels.toList();
  }

  static bool _wordIn(String word, String haystack) {
    if (haystack.contains(word)) {
      return true;
    }
    final bare = _withoutArticle(word);
    return bare != word && haystack.contains(bare);
  }

  /// The word without its leading "ال", so "القلب" also finds "قلب".
  static String _withoutArticle(String word) {
    const article = '\u0627\u0644';
    if (word.length > article.length + 1 && word.startsWith(article)) {
      return word.substring(article.length);
    }
    return word;
  }
}
