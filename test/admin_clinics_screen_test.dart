import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/l10n/gen/app_localizations.dart';
import 'package:medical_appointment_system/models/clinic_model.dart';
import 'package:medical_appointment_system/screens/admin_clinics_screen.dart';
import 'package:medical_appointment_system/services/firestore_service.dart';

/// Answers the one question the screen asks, and nothing else.
class _FakeClinics implements FirestoreService {
  _FakeClinics(this.clinics);

  final List<ClinicModel> clinics;

  @override
  Stream<List<ClinicModel>> clinicsStream({bool activeOnly = false}) =>
      Stream.value(clinics);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  final now = DateTime.now();
  final clinics = [
    ClinicModel(
      id: 'expired',
      name: 'Alpha',
      nameAr: 'ألفا',
      subscriptionEndsAt: now.subtract(const Duration(days: 3)),
    ),
    ClinicModel(
      id: 'ending',
      name: 'Beta',
      nameAr: 'بيتا',
      subscriptionEndsAt: now.add(const Duration(days: 4)),
    ),
    ClinicModel(
      id: 'active',
      name: 'Gamma',
      nameAr: 'جاما',
      subscriptionEndsAt: now.add(const Duration(days: 25)),
    ),
    const ClinicModel(id: 'unset', name: 'Delta', nameAr: 'دلتا'),
  ];

  Future<void> pump(WidgetTester tester, Locale locale) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AdminClinicsScreen(service: _FakeClinics(clinics)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('every clinic shows its own state, on a phone, in Arabic',
      (tester) async {
    await pump(tester, const Locale('ar'));

    // A layout that overflows throws, and the test fails on it.
    expect(tester.takeException(), isNull);
    expect(find.text('ألفا'), findsOneWidget);
    expect(find.text('بيتا'), findsOneWidget);
    // The clinic out of time comes first, then the one about to run out.
    expect(
      tester.getTopLeft(find.text('ألفا')).dy,
      lessThan(tester.getTopLeft(find.text('بيتا')).dy),
    );
    expect(find.textContaining('خلص يوم'), findsOneWidget);
    expect(find.textContaining('باقي 4'), findsOneWidget);

    // The rest are below the fold; they still render when reached.
    await tester.scrollUntilVisible(find.text('جاما'), 200);
    expect(find.text('جاما'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('دلتا'), 200);
    expect(find.text('دلتا'), findsOneWidget);
    expect(find.text('مفيش اشتراك متسجل'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the same screen reads in English', (tester) async {
    await pump(tester, const Locale('en'));

    expect(tester.takeException(), isNull);
    expect(find.text('Alpha'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('No subscription recorded'), 200);
    expect(find.text('No subscription recorded'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
