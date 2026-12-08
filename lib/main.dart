import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'firebase_options.dart';
import 'l10n/gen/app_localizations.dart';
import 'screens/auth_gate.dart';
import 'utils/app_locale.dart';
import 'utils/entry_link.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Month and weekday names for every supported language.
  await initializeDateFormatting();
  // A clinic's link carries its id: `?clinic=<id>`.
  EntryLink.read();
  runApp(
    MedicalAppointmentApp(
      localeController: ValueNotifier<Locale>(const Locale('en')),
    ),
  );
}

class MedicalAppointmentApp extends StatelessWidget {
  /// The language the app is showing. Any screen can change it through
  /// [AppLocale], and the whole app rebuilds in the new language.
  final ValueNotifier<Locale> localeController;

  const MedicalAppointmentApp({super.key, required this.localeController});

  @override
  Widget build(BuildContext context) {
    return AppLocale(
      controller: localeController,
      child: ValueListenableBuilder<Locale>(
        valueListenable: localeController,
        builder: (context, locale, _) {
          return MaterialApp(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}
