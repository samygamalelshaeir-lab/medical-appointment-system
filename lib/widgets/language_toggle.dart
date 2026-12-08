import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../utils/app_locale.dart';

/// Switches the app between English and Arabic from any app bar.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isArabic = AppLocale.isArabic(context);

    return PopupMenuButton<String>(
      icon: const Icon(Icons.translate),
      tooltip: l.language,
      onSelected: (code) => AppLocale.setLanguage(context, code),
      itemBuilder: (context) => [
        CheckedPopupMenuItem<String>(
          value: 'en',
          checked: !isArabic,
          child: Text(l.english),
        ),
        CheckedPopupMenuItem<String>(
          value: 'ar',
          checked: isArabic,
          child: Text(l.arabic),
        ),
      ],
    );
  }
}
