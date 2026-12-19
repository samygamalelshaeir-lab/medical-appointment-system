import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/medicine_label.dart';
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

    final direct = await _searchOnce(query);
    if (direct.isFound || direct.hasError) return direct;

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
}
