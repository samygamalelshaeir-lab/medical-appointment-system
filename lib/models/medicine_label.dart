import '../utils/medicine_text.dart';

/// One drug label as openFDA returns it, cut down to what the app shows.
///
/// The text is kept as the label states it. The only change made to it is the
/// markup cleanup in [cleanLabelText].
class MedicineLabel {
  final String setId;
  final String name;
  final String genericName;
  final List<String> brandNames;
  final List<String> substances;
  final String manufacturer;
  final String dosageForm;
  final String route;
  final String productType;
  final List<String> pharmClasses;
  final String effectiveTime;

  /// openFDA field name to cleaned label text, for every field the app reads.
  final Map<String, String> sections;

  /// UNII codes for the active ingredient(s). They identify the ingredient in
  /// other databases, which is how the Arabic name is looked up.
  final List<String> uniiCodes;

  /// The Arabic name, when a source that carries one has it. Null means no
  /// Arabic name is known, never a translation of the English one.
  final String? arabicName;

  const MedicineLabel({
    required this.setId,
    required this.name,
    required this.genericName,
    required this.brandNames,
    required this.substances,
    required this.manufacturer,
    required this.dosageForm,
    required this.route,
    required this.productType,
    required this.pharmClasses,
    required this.effectiveTime,
    required this.sections,
    required this.uniiCodes,
    this.arabicName,
  });

  factory MedicineLabel.fromFda(Map<String, dynamic> json) {
    final openfda = json['openfda'] is Map<String, dynamic>
        ? json['openfda'] as Map<String, dynamic>
        : const <String, dynamic>{};

    List<String> listOf(String key) => _stringList(openfda[key]);
    String firstOf(String key) {
      final values = listOf(key);
      return values.isEmpty ? '' : values.first;
    }

    final brandNames = listOf('brand_name');
    final genericNames = listOf('generic_name');
    final substances = listOf('substance_name');
    final name = brandNames.isNotEmpty
        ? brandNames.first
        : genericNames.isNotEmpty
            ? genericNames.first
            : substances.isNotEmpty
                ? substances.first
                : '';

    final sections = <String, String>{};
    for (final field in medicineLabelFields) {
      final cleaned = cleanLabelText(_stringList(json[field]).join('\n\n'));
      if (cleaned.isNotEmpty) sections[field] = cleaned;
    }

    return MedicineLabel(
      setId: (json['set_id'] as String?)?.trim() ?? '',
      name: name,
      genericName: genericNames.isNotEmpty ? genericNames.first : '',
      brandNames: brandNames,
      substances: substances,
      manufacturer: firstOf('manufacturer_name'),
      dosageForm: firstOf('dosage_form'),
      route: firstOf('route'),
      productType: firstOf('product_type'),
      pharmClasses: [
        ...listOf('pharm_class_epc'),
        ...listOf('pharm_class_moa'),
      ],
      effectiveTime: (json['effective_time'] as String?)?.trim() ?? '',
      sections: sections,
      uniiCodes: listOf('unii'),
    );
  }

  MedicineLabel withArabicName(String? value) => MedicineLabel(
        setId: setId,
        name: name,
        genericName: genericName,
        brandNames: brandNames,
        substances: substances,
        manufacturer: manufacturer,
        dosageForm: dosageForm,
        route: route,
        productType: productType,
        pharmClasses: pharmClasses,
        effectiveTime: effectiveTime,
        sections: sections,
        uniiCodes: uniiCodes,
        arabicName: value,
      );

  /// The label's own page on DailyMed, the site that publishes it.
  String get dailyMedUrl => setId.isEmpty
      ? ''
      : 'https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=$setId';

  bool get hasSections => sections.isNotEmpty;

  static List<String> _stringList(dynamic value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? const [] : [trimmed];
    }
    if (value is List) {
      return value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    return const [];
  }
}
