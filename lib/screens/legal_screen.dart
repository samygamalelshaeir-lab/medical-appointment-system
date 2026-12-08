import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../widgets/language_toggle.dart';

/// The privacy policy and the terms of use, written for a patient.
///
/// The same screen is opened from the login screen, the registration screen
/// and the profile, so the text a person consents to is always one tap away.
class LegalScreen extends StatelessWidget {
  /// Opens on the terms tab when the screen was opened from "Terms of use".
  final bool showTermsFirst;

  const LegalScreen({super.key, this.showTermsFirst = false});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return DefaultTabController(
      length: 2,
      initialIndex: showTermsFirst ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.legalAndPrivacy),
          actions: const [LanguageToggle()],
          bottom: TabBar(
            tabs: [
              Tab(text: l.privacyPolicyTitle),
              Tab(text: l.termsTitle),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _LegalBody(text: l.privacyPolicyBody),
            _LegalBody(text: l.termsBody),
          ],
        ),
      ),
    );
  }
}

class _LegalBody extends StatelessWidget {
  final String text;

  const _LegalBody({required this.text});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: SelectableText(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
      ),
    );
  }
}
