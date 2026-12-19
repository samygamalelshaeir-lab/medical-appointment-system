import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medical_appointment_system/models/medicine_label.dart';
import 'package:medical_appointment_system/services/medicine_lookup_service.dart';
import 'package:medical_appointment_system/services/translation_service.dart';
import 'package:medical_appointment_system/utils/favourites_store.dart';
import 'package:medical_appointment_system/utils/medicine_aliases.dart';
import 'package:medical_appointment_system/utils/medicine_text.dart';

MedicineLabel _label({
  required String name,
  String generic = '',
  String effectiveTime = '20240101',
  Map<String, String>? sections,
}) {
  return MedicineLabel(
    setId: 'set-$name',
    name: name,
    genericName: generic,
    brandNames: [name],
    substances: const [],
    manufacturer: 'Maker',
    dosageForm: 'TABLET',
    route: 'ORAL',
    productType: 'HUMAN PRESCRIPTION DRUG',
    pharmClasses: const [],
    effectiveTime: effectiveTime,
    sections: sections ?? const {'indications_and_usage': 'text'},
    uniiCodes: const [],
  );
}

void main() {
  group('cleanLabelText', () {
    test('turns markup into plain text without dropping the words', () {
      const raw = '<p>Take <b>one</b> tablet.</p><p>Do not exceed&nbsp;two.</p>';
      expect(cleanLabelText(raw), 'Take one tablet.\nDo not exceed two.');
    });

    test('decodes the entities labels carry', () {
      expect(cleanLabelText('Pain &amp; fever &lt;38&gt;'), 'Pain & fever <38>');
    });

    test('collapses blank runs but keeps paragraph breaks', () {
      expect(cleanLabelText('a\n\n\n\nb'), 'a\n\nb');
    });
  });

  group('buildMedicineSections', () {
    test('puts indications under what-for and keeps the field name', () {
      final sections = buildMedicineSections({
        'indications_and_usage': 'Treats type 2 diabetes.',
      });
      expect(sections.single.kind, MedicineSectionKind.whatFor);
      expect(sections.single.sourceField, 'indications_and_usage');
      expect(sections.single.body, 'Treats type 2 diabetes.');
    });

    test('falls back to purpose when there are no indications', () {
      final sections = buildMedicineSections({'purpose': 'Relieves pain.'});
      expect(sections.single.kind, MedicineSectionKind.whatFor);
      expect(sections.single.sourceField, 'purpose');
    });

    test('keeps the boxed warning ahead of the rest of the warnings', () {
      final sections = buildMedicineSections({
        'warnings_and_cautions': 'Second warning.',
        'boxed_warning': 'First warning.',
      });
      final warnings =
          sections.firstWhere((s) => s.kind == MedicineSectionKind.warnings);
      expect(warnings.body, 'First warning.\n\nSecond warning.');
      expect(warnings.sourceField, 'boxed_warning + warnings_and_cautions');
    });

    test('drops a section the label has nothing for', () {
      final sections = buildMedicineSections({'indications_and_usage': 'x'});
      expect(
        sections.any((s) => s.kind == MedicineSectionKind.sideEffects),
        isFalse,
      );
    });

    test('keeps the pharmacology chapter in its own section, last', () {
      final sections = buildMedicineSections({
        'mechanism_of_action': 'Lowers glucose.',
        'clinical_pharmacology': 'Study after study.',
      });
      expect(sections.first.kind, MedicineSectionKind.howItWorks);
      expect(sections.first.body, 'Lowers glucose.');
      expect(sections.last.kind, MedicineSectionKind.clinicalPharmacology);
      expect(sections.last.body, 'Study after study.');
    });

    test('does not call the pharmacology chapter how it works', () {
      final sections = buildMedicineSections({'clinical_pharmacology': 'x'});
      expect(
        sections.any((s) => s.kind == MedicineSectionKind.howItWorks),
        isFalse,
      );
    });

    test('takes benefits from the patient information text', () {
      final sections = buildMedicineSections({'information_for_patients': 'x'});
      expect(sections.single.kind, MedicineSectionKind.benefits);
    });
  });

  group('normaliseMedicineQuery', () {
    test('trims and collapses spaces without changing the name', () {
      expect(normaliseMedicineQuery('  metformin   hcl '), 'metformin hcl');
    });
  });

  group('formatLabelDate', () {
    test('formats yyyyMMdd', () => expect(formatLabelDate('20251209'), '2025-12-09'));
    test('leaves anything else alone', () => expect(formatLabelDate('2025-12-09'), '2025-12-09'));
  });

  group('MedicineLabel.fromFda', () {
    test('reads the product name, the code of the ingredient and the text', () {
      final label = MedicineLabel.fromFda({
        'set_id': 'abc-123',
        'effective_time': '20250101',
        'indications_and_usage': ['<p>Type 2 diabetes.</p>'],
        'adverse_reactions': ['Nausea.'],
        'openfda': {
          'brand_name': ['Glucophage'],
          'generic_name': ['METFORMIN HYDROCHLORIDE'],
          'substance_name': ['METFORMIN HYDROCHLORIDE'],
          'manufacturer_name': ['Merck'],
          'dosage_form': ['TABLET'],
          'route': ['ORAL'],
          'unii': ['786Z46389E'],
        },
      });

      expect(label.name, 'Glucophage');
      expect(label.genericName, 'METFORMIN HYDROCHLORIDE');
      expect(label.sections['indications_and_usage'], 'Type 2 diabetes.');
      expect(label.uniiCodes, ['786Z46389E']);
      expect(label.dailyMedUrl, contains('setid=abc-123'));
    });

    test('leaves the Arabic name empty until a source supplies one', () {
      final label = MedicineLabel.fromFda({
        'indications_and_usage': ['x'],
        'openfda': {'brand_name': ['X']},
      });
      expect(label.arabicName, isNull);
      expect(label.withArabicName('اكس').arabicName, 'اكس');
    });
  });

  group('MedicineLookupService.rank', () {
    test('puts an exact generic name first', () {
      final ranked = MedicineLookupService.rank([
        _label(name: 'ZITUVIMET', generic: 'SITAGLIPTIN AND METFORMIN'),
        _label(name: 'Metformin Hydrochloride', generic: 'METFORMIN HYDROCHLORIDE'),
        _label(name: 'METFORMIN', generic: 'METFORMIN'),
      ], 'metformin');
      expect(ranked.first.name, 'METFORMIN');
    });

    test('keeps one row per product name', () {
      final ranked = MedicineLookupService.rank([
        _label(name: 'METFORMIN', effectiveTime: '20240101'),
        _label(name: 'metformin', effectiveTime: '20250101'),
      ], 'metformin');
      expect(ranked.length, 1);
    });

    test('newest label first when the names match equally', () {
      final ranked = MedicineLookupService.rank([
        _label(name: 'Metformin XR', effectiveTime: '20200101'),
        _label(name: 'Metformin IR', effectiveTime: '20250101'),
      ], 'metformin');
      expect(ranked.first.name, 'Metformin IR');
    });

    test('never returns more than ten rows', () {
      final labels = List.generate(
        15,
        (index) => _label(name: 'Metformin $index'),
      );
      expect(MedicineLookupService.rank(labels, 'metformin').length, 10);
    });
  });

  group('medicineTextDirection', () {
    test('reads English label text left to right', () {
      expect(
        medicineTextDirection('Metformin is used', TextDirection.rtl),
        TextDirection.ltr,
      );
    });

    test('keeps an Arabic note right to left', () {
      expect(
        medicineTextDirection('لا يوجد اسم عربي', TextDirection.ltr),
        TextDirection.rtl,
      );
    });

    test('keeps the fallback when there are no letters', () {
      expect(
        medicineTextDirection('1234 ( 1 )', TextDirection.rtl),
        TextDirection.rtl,
      );
    });
  });

  test('ltrIsolate keeps a date in its own order', () {
    expect(ltrIsolate('2026-09-09'), '\u202A2026-09-09\u202C');
  });

  group('MedicineLookupService.search', () {
    MedicineLookupService serviceReturning(int status, String body) {
      return MedicineLookupService(
        client: MockClient((request) async => http.Response(body, status,
            headers: const {'content-type': 'application/json; charset=utf-8'})),
      );
    }

    test('reads a label out of the answer', () async {
      final service = serviceReturning(
        200,
        '{"results":[{"set_id":"s1","indications_and_usage":["Type 2 diabetes."],'
            '"openfda":{"brand_name":["Glucophage"],"generic_name":["METFORMIN"]}}]}',
      );
      final outcome = await service.search(' metformin ');
      expect(outcome.isFound, isTrue);
      expect(outcome.matches.single.name, 'Glucophage');
    });

    test('an unknown name is not found, not an error', () async {
      final outcome = await serviceReturning(404, '{"error":{"code":"NOT_FOUND"}}')
          .search('nosuchmedicine');
      expect(outcome.isFound, isFalse);
      expect(outcome.hasError, isFalse);
    });

    test('a term the database cannot index is not found either', () async {
      final outcome = await serviceReturning(400, '{"error":{"code":"INVALID_SEARCH"}}')
          .search('بندول');
      expect(outcome.isFound, isFalse);
      expect(outcome.hasError, isFalse);
    });

    test('a broken answer is reported as a server error', () async {
      final outcome = await serviceReturning(500, 'oops').search('metformin');
      expect(outcome.hasError, isTrue);
      expect(outcome.error, MedicineLookupError.server);
    });

    test('an empty query asks the source nothing', () async {
      final outcome = await serviceReturning(200, '{"results":[]}').search('   ');
      expect(outcome.isFound, isFalse);
      expect(outcome.hasError, isFalse);
    });
  });

  group('medicineAliasTarget', () {
    test('maps the names Egyptians type to the indexed name', () {
      expect(medicineAliasTarget('paracetamol'), 'acetaminophen');
      expect(medicineAliasTarget(' Paracetamol '), 'acetaminophen');
      expect(medicineAliasTarget('cataflam'), 'diclofenac');
    });

    test('leaves a name it does not know alone', () {
      expect(medicineAliasTarget('metformin'), isNull);
      expect(medicineAliasTarget('بندول'), isNull);
    });

    test('every alias searches a name the table itself does not shadow', () {
      for (final alias in medicineAliases) {
        expect(alias.typed, isNot(alias.searched));
        expect(alias.typed, equals(alias.typed.toLowerCase()));
        expect(alias.searched, equals(alias.searched.toLowerCase()));
      }
    });
  });

  group('searching a name the source does not index', () {
    test('falls back to the verified alias and says which name it used', () async {
      final service = MedicineLookupService(
        client: MockClient((request) async {
          if (request.url.query.contains('acetaminophen')) {
            return http.Response(
              '{"results":[{"set_id":"s1","indications_and_usage":["Fever and pain."],'
              '"openfda":{"generic_name":["ACETAMINOPHEN"]}}]}',
              200,
            );
          }
          return http.Response('{"error":{"code":"NOT_FOUND"}}', 404);
        }),
      );
      final outcome = await service.search('paracetamol');
      expect(outcome.isFound, isTrue);
      expect(outcome.searchedAs, 'acetaminophen');
    });

    test('an unknown name still reports not found, with no alias', () async {
      final service = MedicineLookupService(
        client: MockClient((request) async => http.Response('{}', 404)),
      );
      final outcome = await service.search('nosuchmedicine');
      expect(outcome.isFound, isFalse);
      expect(outcome.searchedAs, isNull);
    });
  });

  group('TranslationService.chunk', () {
    test('keeps short text in one piece', () {
      expect(TranslationService.chunk('Short text.', 100), ['Short text.']);
    });

    test('splits long text and loses nothing', () {
      final text = List.generate(20, (i) => 'Sentence number $i is here.').join(' ');
      final chunks = TranslationService.chunk(text, 120);
      expect(chunks.length, greaterThan(1));
      for (final chunk in chunks) {
        expect(chunk.length, lessThanOrEqualTo(120));
      }
      expect(chunks.join(' ').replaceAll(' ', ''), text.replaceAll(' ', ''));
    });
  });

  group('FavouritesStore', () {
    test('saves a medicine once and removes it on the second toggle', () async {
      const medicine = SavedMedicine(
        setId: 'set-1',
        name: 'Metformin',
        genericName: 'METFORMIN HYDROCHLORIDE',
      );
      var items = await FavouritesStore.toggle(medicine);
      expect(items.any((item) => item.setId == 'set-1'), isTrue);

      items = await FavouritesStore.toggle(medicine);
      expect(items.any((item) => item.setId == 'set-1'), isFalse);
    });

    test('keeps the newest medicine first', () async {
      await FavouritesStore.remove('a');
      await FavouritesStore.remove('b');
      await FavouritesStore.toggle(const SavedMedicine(setId: 'a', name: 'A', genericName: ''));
      final items = await FavouritesStore.toggle(
        const SavedMedicine(setId: 'b', name: 'B', genericName: ''),
      );
      expect(items.first.setId, 'b');
      await FavouritesStore.remove('a');
      await FavouritesStore.remove('b');
    });
  });

  group('MedicineLookupService.alternativesFor', () {
    test('returns other brands of the same ingredient and skips the same label', () async {
      final service = MedicineLookupService(
        client: MockClient((request) async => http.Response(
              '{"results":['
              '{"set_id":"same","indications_and_usage":["x"],"openfda":{"brand_name":["Metformin"]}},'
              '{"set_id":"other","indications_and_usage":["x"],"openfda":{"brand_name":["Glucophage"]}}'
              ']}',
              200,
            )),
      );
      final label = _label(name: 'Metformin', generic: 'METFORMIN HYDROCHLORIDE');
      final others = await service.alternativesFor(label);
      expect(others.map((item) => item.name), ['Glucophage']);
    });
  });

  group('MedicineLookupService.search with an Arabic name', () {
    test('resolves the Arabic label to the English ingredient name, then searches by it', () async {
      final calls = <String>[];
      final service = MedicineLookupService(
        client: MockClient((request) async {
          calls.add(request.url.host);
          if (request.url.host == 'query.wikidata.org') {
            return http.Response(
              '{"results":{"bindings":[{"en":{"type":"literal","value":"metformin"}}]}}',
              200,
            );
          }
          return http.Response(
            '{"results":[{"set_id":"s1","indications_and_usage":["x"],'
            '"openfda":{"generic_name":["METFORMIN HYDROCHLORIDE"],"brand_name":["Glucophage"]}}]}',
            200,
          );
        }),
      );
      final outcome = await service.search('ميتفورمين');
      expect(calls.first, 'query.wikidata.org');
      expect(outcome.isFound, isTrue);
      expect(outcome.searchedAs, 'metformin');
    });

    test('an Arabic name Wikidata does not know stays not found', () async {
      final service = MedicineLookupService(
        client: MockClient((request) async =>
            http.Response('{"results":{"bindings":[]}}', 200)),
      );
      final outcome = await service.search('بندول');
      expect(outcome.isFound, isFalse);
      expect(outcome.hasError, isFalse);
    });
  });
}
