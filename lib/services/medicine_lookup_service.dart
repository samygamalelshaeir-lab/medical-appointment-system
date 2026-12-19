import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/medicine_label.dart';
import '../utils/egyptian_brands.dart';
import '../utils/medicine_aliases.dart';
import '../utils/medicine_text.dart';

/// Why a lookup did not come back with an answer.
enum MedicineLookupError {
  /// The request never reached the source, or timed out.
  network,

  /// The source answered, but not with a usable result.
  server,
}

/// What one search returned.
///
/// No matches with no error means the source has nothing under that name, and
/// the screen says so. Nothing is offered as a near match.
class MedicineSearchOutcome {
  final List<MedicineLabel> matches;
  final MedicineLookupError? error;

  /// The name actually searched, when it differs from what was typed because a
  /// verified alias was used. Null when the typed name was searched as it is.
  final String? searchedAs;

  const MedicineSearchOutcome({
    this.matches = const [],
    this.error,
    this.searchedAs,
  });

  bool get isFound => matches.isNotEmpty;
  bool get hasError => error != null;
}

/// Looks a medicine up in the openFDA drug label database, and its Arabic name
/// up in Wikidata.
///
/// openFDA publishes the labelling the US Food and Drug Administration approved
/// for each product: no key, no account, free to call. The app shows that text
/// and names the source on the screen; it never writes its own medical claims.
///
/// The Arabic name is not in the label. It comes from Wikidata, joined on the
/// active ingredient's UNII code, which both databases carry. When Wikidata has
/// no Arabic label the app shows the English name and says there is none; it
/// never translates or invents one.
class MedicineLookupService {
  MedicineLookupService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String sourceName = 'openFDA';
  static const String sourcePage = 'https://open.fda.gov/apis/drug/label/';
  static const String wikidataPage = 'https://www.wikidata.org';
  static const Duration _timeout = Duration(seconds: 20);
  static const int _limit = 40;
  static const int _maxResults = 10;

  Future<MedicineSearchOutcome> search(String rawQuery) async {
    final query = normaliseMedicineQuery(rawQuery);
    if (query.isEmpty) return const MedicineSearchOutcome();

    // An Arabic name is never in the label database. Resolve it to the
    // ingredient through Wikidata (an exact label match, not a guess) and
    // search the labels by that name.
    var isArabic = false;
    if (_hasArabic(query)) {
      isArabic = true;
      final english = await englishNameForArabicName(query);
      if (english != null) {
        final byIngredient = await _searchOnce(english);
        if (byIngredient.isFound) {
          return MedicineSearchOutcome(
            matches: byIngredient.matches,
            searchedAs: english,
          );
        }
      }
      // Wikidata has no such label: the Egyptian brand table also carries
      // Arabic brand names, so fall through to it rather than stopping here.
    }

    final direct =
        isArabic ? const MedicineSearchOutcome() : await _searchOnce(query);
    if (direct.isFound || direct.hasError) return direct;

    // An Egyptian brand name: the register lists the brand with an active
    // ingredient, so search that ingredient and let the screen say which name
    // was used. The brand table only carries rows two Egyptian drug datasets
    // agree on and that this source answers for.
    final brand = egyptianBrandFor(query);
    if (brand != null && brand.searched != query.toLowerCase()) {
      final viaBrand = await _searchOnce(brand.searched);
      if (viaBrand.isFound) {
        return MedicineSearchOutcome(
          matches: viaBrand.matches,
          searchedAs: brand.searched,
        );
      }
      if (viaBrand.hasError) return viaBrand;
    }

    // Nothing under the typed name: try a name a source has confirmed is the
    // same drug, and say on screen which name was used.
    final alias = medicineAliasTarget(query);
    if (alias == null || alias == query.toLowerCase()) return direct;

    final aliased = await _searchOnce(alias);
    if (!aliased.isFound) return direct;
    return MedicineSearchOutcome(matches: aliased.matches, searchedAs: alias);
  }

  Future<MedicineSearchOutcome> _searchOnce(String query) async {
    final http.Response response;
    try {
      response = await _client.get(_searchUri(query)).timeout(_timeout);
    } on Exception {
      return const MedicineSearchOutcome(error: MedicineLookupError.network);
    }

    // openFDA answers 404 when nothing in the database matches the search, and
    // 400 when the search term itself cannot be indexed (Arabic script, for
    // example). Both mean the database has nothing under that name, so both are
    // reported as "not found" rather than as a connection problem.
    if (response.statusCode == 404 || response.statusCode == 400) {
      return const MedicineSearchOutcome();
    }
    if (response.statusCode != 200) {
      return const MedicineSearchOutcome(error: MedicineLookupError.server);
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        return const MedicineSearchOutcome(error: MedicineLookupError.server);
      }
      final results = decoded['results'];
      final labels = results is List
          ? results
              .whereType<Map<String, dynamic>>()
              .map(MedicineLabel.fromFda)
              .where((label) => label.hasSections)
              .toList()
          : <MedicineLabel>[];
      return MedicineSearchOutcome(matches: rank(labels, query));
    } on FormatException {
      return const MedicineSearchOutcome(error: MedicineLookupError.server);
    }
  }

  /// The Arabic name for a drug's active ingredient, or null when none exists.
  ///
  /// [uniiCodes] come from the label. Only plain alphanumeric codes are sent, so
  /// nothing a label contains can change the query.
  Future<String?> arabicNameFor(List<String> uniiCodes) async {
    for (final unii in uniiCodes.take(3)) {
      if (!RegExp(r'^[A-Za-z0-9]{4,20}$').hasMatch(unii)) continue;
      final query = 'SELECT ?label WHERE { '
          '?item wdt:P652 "$unii" . '
          '?item rdfs:label ?label . '
          'FILTER(lang(?label) = "ar") '
          '} LIMIT 1';
      final uri = Uri.https('query.wikidata.org', '/sparql', {
        'query': query,
        'format': 'json',
      });
      try {
        final response = await _client.get(
          uri,
          headers: const {'Accept': 'application/sparql-results+json'},
        ).timeout(_timeout);
        if (response.statusCode != 200) continue;
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is! Map<String, dynamic>) continue;
        final results = decoded['results'];
        if (results is! Map<String, dynamic>) continue;
        final bindings = results['bindings'];
        if (bindings is! List || bindings.isEmpty) continue;
        final first = bindings.first;
        if (first is! Map<String, dynamic>) continue;
        final label = first['label'];
        if (label is Map<String, dynamic>) {
          final value = label['value'];
          if (value is String && value.trim().isNotEmpty) return value.trim();
        }
      } on Exception {
        continue;
      }
    }
    return null;
  }

  /// Searches the three name fields openFDA indexes for a product's name.
  ///
  /// The typed name is quoted, so the source matches it as a name rather than
  /// as a word anywhere in the label text.
  Uri _searchUri(String query) {
    final term = Uri.encodeComponent('"$query"');
    final search = 'openfda.brand_name:$term'
        '+OR+openfda.generic_name:$term'
        '+OR+openfda.substance_name:$term';
    return Uri.parse('https://api.fda.gov/drug/label.json?search=$search&limit=$_limit');
  }

  /// Puts the plainest match first: an exact name match, then names that begin
  /// with what was typed, then the rest, newest label first inside each group.
  ///
  /// Every result keeps the name the source gives it, so a broad result can
  /// never pass itself off as the typed name.
  static List<MedicineLabel> rank(List<MedicineLabel> labels, String query) {
    final wanted = query.toLowerCase();

    int score(MedicineLabel label) {
      final names = <String>[
        label.genericName.toLowerCase(),
        ...label.brandNames.map((brand) => brand.toLowerCase()),
      ];
      if (names.any((name) => name == wanted)) return 0;
      if (names.any((name) => name.startsWith(wanted))) return 1;
      return 2;
    }

    final sorted = [...labels]..sort((a, b) {
        final byScore = score(a).compareTo(score(b));
        if (byScore != 0) return byScore;
        return b.effectiveTime.compareTo(a.effectiveTime);
      });

    final seen = <String>{};
    final ranked = <MedicineLabel>[];
    for (final label in sorted) {
      if (!seen.add(label.name.toLowerCase())) continue;
      ranked.add(label);
      if (ranked.length >= _maxResults) break;
    }
    return ranked;
  }

  /// The label with this set id, for reopening a saved medicine.
  Future<MedicineLabel?> labelForSetId(String setId) async {
    if (setId.isEmpty) return null;
    final uri = Uri.parse(
      'https://api.fda.gov/drug/label.json?search=set_id:${Uri.encodeComponent('"$setId"')}&limit=1',
    );
    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final results = decoded['results'];
      if (results is! List) return null;
      for (final item in results.whereType<Map<String, dynamic>>()) {
        final label = MedicineLabel.fromFda(item);
        if (label.hasSections) return label;
      }
    } on Exception {
      return null;
    }
    return null;
  }

  /// Other products that carry the same active ingredient.
  ///
  /// Read from the same label source, by the ingredient name the label itself
  /// gives. A different brand can differ in strength and form, so the screen
  /// says so rather than calling them swaps.
  Future<List<MedicineLabel>> alternativesFor(MedicineLabel label) async {
    final ingredient = label.genericName.isNotEmpty
        ? label.genericName
        : label.substances.isNotEmpty
            ? label.substances.first
            : '';
    if (ingredient.isEmpty) return const [];

    final term = Uri.encodeComponent('"$ingredient"');
    final uri = Uri.parse(
      'https://api.fda.gov/drug/label.json?search=openfda.generic_name:$term&limit=30',
    );
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on Exception {
      return const [];
    }
    if (response.statusCode != 200) return const [];

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return const [];
      final results = decoded['results'];
      if (results is! List) return const [];
      final seen = <String>{label.name.toLowerCase()};
      final others = <MedicineLabel>[];
      for (final item in results.whereType<Map<String, dynamic>>()) {
        final other = MedicineLabel.fromFda(item);
        if (other.setId == label.setId || other.name.isEmpty) continue;
        if (!seen.add(other.name.toLowerCase())) continue;
        others.add(other);
        if (others.length >= 6) break;
      }
      return others;
    } on FormatException {
      return const [];
    }
  }

  /// The English name of the ingredient an Arabic drug name refers to.
  ///
  /// Wikidata carries the Arabic label, the English label and the UNII code for
  /// the same item, so the join is on the item rather than on a similarity
  /// score. Only an exact Arabic label match counts, and the name returned is
  /// the English label Wikidata holds for that item, never a translation of
  /// ours. Anything else returns null.
  Future<String?> englishNameForArabicName(String arabicName) async {
    final safe = arabicName.replaceAll('"', ' ').trim();
    if (safe.isEmpty) return null;
    final query = 'SELECT ?en WHERE { '
        '?item rdfs:label "$safe"@ar . '
        '?item rdfs:label ?en . '
        'FILTER(lang(?en) = "en") '
        '} LIMIT 1';
    final uri = Uri.https('query.wikidata.org', '/sparql', {
      'query': query,
      'format': 'json',
    });
    try {
      final response = await _client.get(
        uri,
        headers: const {'Accept': 'application/sparql-results+json'},
      ).timeout(_timeout);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final results = decoded['results'];
      if (results is! Map<String, dynamic>) return null;
      final bindings = results['bindings'];
      if (bindings is! List || bindings.isEmpty) return null;
      final first = bindings.first;
      if (first is! Map<String, dynamic>) return null;
      final en = first['en'];
      if (en is Map<String, dynamic>) {
        final value = en['value'];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
    } on Exception {
      return null;
    }
    return null;
  }

  static bool _hasArabic(String text) {
    for (final rune in text.runes) {
      if (rune >= 0x0600 && rune <= 0x06FF) return true;
      if (rune >= 0x0750 && rune <= 0x077F) return true;
    }
    return false;
  }
}
