/// Text helpers for the drug labels the app reads from openFDA.
///
/// Everything here is a pure function: no Flutter imports, no network, so the
/// rules that decide what the screen shows can be unit-tested on their own.
library;

import 'dart:ui' show TextDirection;

/// The label fields the app reads, in the order a label usually carries them.
///
/// The names are openFDA's own field names. They are shown under each section
/// heading so a reader can see which part of the label a paragraph came from.
const List<String> medicineLabelFields = [
  'indications_and_usage',
  'mechanism_of_action',
  'purpose',
  'clinical_pharmacology',
  'information_for_patients',
  'adverse_reactions',
  'boxed_warning',
  'warnings_and_cautions',
  'contraindications',
  'dosage_and_administration',
  'drug_interactions',
  'pregnancy',
  'nursing_mothers',
];

/// The sections the medicine screen shows, in order.
enum MedicineSectionKind {
  whatFor,
  howItWorks,
  benefits,
  sideEffects,
  warnings,
  contraindications,
  dosage,
  interactions,
  pregnancy,
  clinicalPharmacology,
}

/// One block of label text, tied to the field or fields it came from.
class MedicineSection {
  final MedicineSectionKind kind;

  /// The openFDA field name(s), joined with ' + ' when a section merges two.
  final String sourceField;

  /// The label text itself, untouched apart from markup cleanup.
  final String body;

  const MedicineSection({
    required this.kind,
    required this.sourceField,
    required this.body,
  });
}

/// Turns the markup some labels carry into plain text.
///
/// Nothing is shortened, reordered or reworded: tags become line breaks and
/// the common HTML entities are decoded. What is left is what the label says.
String cleanLabelText(String raw) {
  var text = raw;
  text = text.replaceAll(
    RegExp(r'<\s*(br|/p|/li|/div|/tr|/h[1-6])\s*/?\s*>', caseSensitive: false),
    '\n',
  );
  text = text.replaceAll(RegExp(r'<[^>]*>'), ' ');
  text = text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'");
  text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
  text = text.replaceAll(RegExp(r' *\n *'), '\n');
  text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return text.trim();
}

/// Builds the screen's sections out of a label's fields.
///
/// A section is dropped when the label has nothing for it. "What it is used
/// for" falls back to the OTC `purpose` field, and "how it works" falls back to
/// the clinical pharmacology text, because many labels carry only one of them.
/// Warnings keep the boxed warning first: it is the strongest wording the
/// source has, so it is never buried or softened.
List<MedicineSection> buildMedicineSections(Map<String, String> fields) {
  final sections = <MedicineSection>[];

  void add(MedicineSectionKind kind, List<String> sources) {
    final bodies = <String>[];
    final used = <String>[];
    for (final field in sources) {
      final body = (fields[field] ?? '').trim();
      if (body.isEmpty) continue;
      bodies.add(body);
      used.add(field);
    }
    if (bodies.isEmpty) return;
    sections.add(MedicineSection(
      kind: kind,
      sourceField: used.join(' + '),
      body: bodies.join('\n\n'),
    ));
  }

  add(MedicineSectionKind.whatFor, ['indications_and_usage', 'purpose']);
  add(MedicineSectionKind.howItWorks, ['mechanism_of_action']);
  add(MedicineSectionKind.benefits, ['information_for_patients']);
  add(MedicineSectionKind.sideEffects, ['adverse_reactions']);
  add(MedicineSectionKind.warnings, ['boxed_warning', 'warnings_and_cautions']);
  add(MedicineSectionKind.contraindications, ['contraindications']);
  add(MedicineSectionKind.dosage, ['dosage_and_administration']);
  add(MedicineSectionKind.interactions, ['drug_interactions']);
  add(MedicineSectionKind.pregnancy, ['pregnancy', 'nursing_mothers']);
  // The label's pharmacology chapter is kept, but at the end: it is a long
  // study-by-study text, and it is not the same thing as how the drug works.
  add(MedicineSectionKind.clinicalPharmacology, ['clinical_pharmacology']);
  return sections;
}

/// Trims a typed name and collapses runs of spaces. Nothing else is changed:
/// the name is searched exactly as typed.
String normaliseMedicineQuery(String raw) =>
    raw.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Formats an openFDA `effective_time` (yyyyMMdd) as yyyy-MM-dd.
///
/// Returns the input unchanged when it is not in that shape, so a surprising
/// value is shown rather than silently dropped.
String formatLabelDate(String raw) {
  final value = raw.trim();
  if (value.length != 8) return value;
  final year = value.substring(0, 4);
  final month = value.substring(4, 6);
  final day = value.substring(6, 8);
  if (int.tryParse(year) == null || int.tryParse(month) == null || int.tryParse(day) == null) {
    return value;
  }
  return '$year-$month-$day';
}

/// Marks a value as left-to-right so a name or a date keeps its own order
/// inside an Arabic paragraph.
String ltrIsolate(String value) => '\u202A$value\u202C';

/// The direction a block of label text should be read in.
///
/// Label text is English, but a note written in Arabic keeps the app's own
/// direction. The first letter that is Arabic or Latin decides; a block with
/// neither keeps [fallback].
TextDirection medicineTextDirection(String text, TextDirection fallback) {
  for (final rune in text.runes) {
    if (rune >= 0x0600 && rune <= 0x06FF) return TextDirection.rtl;
    if (rune >= 0x0750 && rune <= 0x077F) return TextDirection.rtl;
    if ((rune >= 0x41 && rune <= 0x5A) || (rune >= 0x61 && rune <= 0x7A)) {
      return TextDirection.ltr;
    }
  }
  return fallback;
}
