import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/gen/app_localizations.dart';
import '../utils/whatsapp.dart';

/// Sends the patient their booking confirmation through the clinic's own
/// WhatsApp, in one tap.
///
/// Nothing is sent by the app: the button opens WhatsApp with the Arabic
/// message already written and addressed to the patient, and whoever is
/// holding the phone taps send. When the patient has no usable number the
/// button is not drawn at all, so the screen degrades quietly.
class WhatsAppConfirmButton extends StatelessWidget {
  final String? phone;
  final String doctorName;
  final DateTime when;
  final int position;
  final double fee;

  const WhatsAppConfirmButton({
    super.key,
    required this.phone,
    required this.doctorName,
    required this.when,
    this.position = 0,
    this.fee = 0,
  });

  Future<void> _open(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final uri = WhatsAppConfirmation.link(
      phone: phone,
      doctorName: doctorName,
      when: when,
      position: position,
      fee: fee,
    );
    if (uri == null) return;

    final opened = await launchUrl(uri, webOnlyWindowName: '_blank');
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(l.couldNotOpenLink)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (WhatsAppConfirmation.normalise(phone) == null) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);

    return OutlinedButton.icon(
      onPressed: () => _open(context),
      icon: const Icon(Icons.chat_outlined),
      label: Text(l.sendWhatsAppConfirmation),
    );
  }
}
