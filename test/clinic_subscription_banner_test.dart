import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/l10n/gen/app_localizations.dart';
import 'package:medical_appointment_system/models/clinic_model.dart';
import 'package:medical_appointment_system/services/firestore_service.dart';
import 'package:medical_appointment_system/widgets/clinic_subscription_banner.dart';

/// Answers the one question the banner asks, and nothing else.
class _FakeClinic implements FirestoreService {
  _FakeClinic(this.clinic);

  final ClinicModel clinic;

  @override
  Stream<ClinicModel?> clinicStream(String clinicId) => Stream.value(clinic);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  final now = DateTime.now();

  Future<void> pump(WidgetTester tester, ClinicModel clinic) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ClinicSubscriptionBanner(
            clinicId: clinic.id,
            service: _FakeClinic(clinic),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a clinic out of time tells the doctor, and offers the number',
      (tester) async {
    await pump(
      tester,
      ClinicModel(
        id: 'c',
        name: 'Clinic',
        nameAr: 'عيادة',
        subscriptionEndsAt: now.subtract(const Duration(days: 2)),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('اشتراك عيادتك خلص'), findsOneWidget);
    expect(find.textContaining('+201023376894'), findsOneWidget);
    expect(find.byIcon(Icons.chat_outlined), findsOneWidget);
  });

  testWidgets('a clinic with days left only warns', (tester) async {
    await pump(
      tester,
      ClinicModel(
        id: 'c',
        name: 'Clinic',
        nameAr: 'عيادة',
        subscriptionEndsAt: now.add(const Duration(days: 3)),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.textContaining('هينتهي بعد 3 يوم'), findsOneWidget);
  });

  testWidgets('a clinic in good standing says nothing', (tester) async {
    await pump(
      tester,
      ClinicModel(
        id: 'c',
        name: 'Clinic',
        nameAr: 'عيادة',
        subscriptionEndsAt: now.add(const Duration(days: 20)),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(Card), findsNothing);
  });
}
