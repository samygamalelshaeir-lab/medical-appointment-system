import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/error_messages.dart';
import '../widgets/language_toggle.dart';
import 'legal_screen.dart';

/// Shown to an account that exists but has no consent record.
///
/// Accounts created before the privacy policy and terms were added never
/// agreed to them. They see this screen on their next sign-in and cannot
/// reach the app until they do.
class ConsentGateScreen extends StatefulWidget {
  final UserModel user;

  const ConsentGateScreen({super.key, required this.user});

  @override
  State<ConsentGateScreen> createState() => _ConsentGateScreenState();
}

class _ConsentGateScreenState extends State<ConsentGateScreen> {
  final _service = FirestoreService();
  final _authService = AuthService();
  bool _agreed = false;
  bool _isSaving = false;

  Future<void> _accept() async {
    final l = AppLocalizations.of(context);
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.consentRequired)),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _service.recordConsent(widget.user.uid);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.consentGateTitle),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.privacy_tip_outlined, size: 56),
              const SizedBox(height: 16),
              Text(l.consentGateBody, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: (value) =>
                        setState(() => _agreed = value ?? false),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LegalScreen(),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          l.consentAgree,
                          style: const TextStyle(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isSaving ? null : _accept,
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l.consentGateButton),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _authService.signOut,
                icon: const Icon(Icons.logout),
                label: Text(l.logOut),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
