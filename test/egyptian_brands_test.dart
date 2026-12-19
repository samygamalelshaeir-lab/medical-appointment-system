import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medical_appointment_system/services/medicine_lookup_service.dart';
import 'package:medical_appointment_system/utils/egyptian_brands.dart';

void main() {
  group('the Egyptian brand table', () {
    test('every row is complete and searchable', () {
      expect(egyptianBrands.length, greaterThan(1000));
      for (final row in egyptianBrands) {
        expect(row.brand.trim(), isNotEmpty, reason: 'a row has no brand');
        expect(row.brand, row.brand.toLowerCase(),
            reason: '${row.brand} is not lower case');
        expect(row.ingredients, isNotEmpty,
            reason: '${row.brand} has no ingredient');
        expect(row.ingredients, contains(row.searched),
            reason: '${row.brand} searches ${row.searched}, which is not one '
                'of its own ingredients');
        expect(row.searched, row.searched.toLowerCase());
        expect(row.ingredients.every((i) => i == i.toLowerCase()), isTrue,
            reason: '${row.brand} has an ingredient that is not lower case');
      }
    });

    test('no brand appears twice', () {
      final seen = <String>{};
      for (final row in egyptianBrands) {
        expect(seen.add(row.brand), isTrue, reason: '${row.brand} is repeated');
      }
    });

    test('the brands people actually ask about resolve to the right drug', () {
      const expected = {
        'brufen': 'ibuprofen',
        'concor': 'bisoprolol',
        'congestal': 'chlorpheniramine',
        'ponstan': 'mefenamic acid',
        'telfast': 'fexofenadine',
        'controloc': 'pantoprazole',
        'amoxil': 'amoxicillin',
        'augmentin': 'amoxicillin',
        'cataflam': 'diclofenac',
        'voltaren': 'diclofenac',
        'flagyl': 'metronidazole',
        'ventolin': 'albuterol',
        'zithromax': 'azithromycin',
      };
      expected.forEach((brand, ingredient) {
        expect(egyptianBrandFor(brand)?.searched, ingredient,
            reason: '$brand should resolve to $ingredient');
      });
    });

    test('combination products keep every ingredient', () {
      final congestal = egyptianBrandFor('congestal');
      expect(congestal, isNotNull);
      expect(congestal!.ingredients.length, greaterThan(1));
      expect(congestal.ingredients, contains('acetaminophen'));
    });

    test('a brand family is marked as one', () {
      final ponstan = egyptianBrandFor('ponstan');
      expect(ponstan, isNotNull);
      expect(ponstan!.family, isTrue);
    });

    test('Arabic names resolve, however the hamza is typed', () {
      expect(egyptianBrandFor('بروفين')?.searched, 'ibuprofen');
      expect(egyptianBrandFor('كونجستال')?.searched, 'chlorpheniramine');
      expect(egyptianBrandFor('فلاجيل')?.searched, 'metronidazole');
      // أ and ا are the same letter to a person typing.
      expect(egyptianBrandFor('أوجمنتين')?.searched,
          egyptianBrandFor('اوجمنتين')?.searched);
    });

    test('a unique beginning of a name resolves, an ambiguous one does not', () {
      // actif is the start of one brand only; bruf is the start of brufen and
      // of the brufemol products, so it resolves to nothing.
      expect(egyptianBrandFor('actif')?.searched, 'diclofenac');
      expect(egyptianBrandFor('bruf'), isNull);
      expect(egyptianBrandFor('con'), isNull,
          reason: 'concor, congestal and controloc all start that way');
    });

    test('the Arabic name of a brand family resolves without its qualifier', () {
      // The register only lists بونستان فورت, and ponstan is its whole family.
      expect(egyptianBrandFor('بونستان')?.searched, 'mefenamic acid');
    });

    test('a name the table does not carry resolves to nothing', () {
      expect(egyptianBrandFor('nosuchbrand'), isNull);
      expect(egyptianBrandFor(''), isNull);
      expect(egyptianBrandFor('   '), isNull);
    });
  });

  group('looking up an Egyptian brand', () {
    test('searches the active ingredient and says which name it used', () async {
      final service = MedicineLookupService(
        client: MockClient((request) async {
          if (request.url.query.contains('ibuprofen')) {
            return http.Response(
              '{"results":[{"set_id":"s1","indications_and_usage":["Pain and fever."],'
              '"openfda":{"generic_name":["IBUPROFEN"]}}]}',
              200,
            );
          }
          return http.Response('{"error":{"code":"NOT_FOUND"}}', 404);
        }),
      );
      final outcome = await service.search('brufen');
      expect(outcome.isFound, isTrue);
      expect(outcome.searchedAs, 'ibuprofen');
    });

    test('an Arabic brand name is looked up the same way', () async {
      final service = MedicineLookupService(
        client: MockClient((request) async {
          if (request.url.query.contains('metronidazole')) {
            return http.Response(
              '{"results":[{"set_id":"s2","indications_and_usage":["Infection."],'
              '"openfda":{"generic_name":["METRONIDAZOLE"]}}]}',
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );
      final outcome = await service.search('فلاجيل');
      expect(outcome.isFound, isTrue);
      expect(outcome.searchedAs, 'metronidazole');
    });

    test('a brand whose ingredient has no label still reports not found',
        () async {
      final service = MedicineLookupService(
        client: MockClient((request) async => http.Response('{}', 404)),
      );
      final outcome = await service.search('brufen');
      expect(outcome.isFound, isFalse);
      expect(outcome.searchedAs, isNull);
    });
  });
}
