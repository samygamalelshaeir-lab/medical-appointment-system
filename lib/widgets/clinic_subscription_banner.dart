import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/clinic_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/subscription.dart';
import '../utils/whatsapp.dart';

/// The doctor's own notice about the clinic's paid month.
///
/// It shows nothing while the month is running normally. When the clinic has
/// a week or less left it warns the doctor, and once the month is over it says
/// plainly that patients cannot book until it is renewed. The clinic's data is
/// never touched; only booking stops.
class ClinicSubscriptionBanner extends StatefulWidget {
  final String clinicId;

  /// The service this banner reads through. The app leaves it empty; a test
  /// passes its own so it can show a clinic without Firestore.
  final FirestoreService? service;

  const ClinicSubscriptionBanner({
    super.key,
    required this.clinicId,
    this.service,
  });

  @override
  State<ClinicSubscriptionBanner> createState() =>
      _ClinicSubscriptionBannerState();
}

class _ClinicSubscriptionBannerState extends State<ClinicSubscriptionBanner> {
  late final Stream<ClinicModel?> _clinic =
      (widget.service ?? FirestoreService()).clinicStream(widget.clinicId);

  /// Opens WhatsApp on the app owner's line, with nothing pre-written: the
  /// doctor says what they need. The app never sends anything itself.
  Future<void> _openWhatsApp(String digits) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final opened = await launchUrl(
      Uri.https('wa.me', '/$digits'),
      webOnlyWindowName: '_blank',
    );
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(l.couldNotOpenLink)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return StreamBuilder<ClinicModel?>(
      stream: _clinic,
      builder: (context, snapshot) {
        final clinic = snapshot.data;
        if (clinic == null) return const SizedBox.shrink();

        final now = DateTime.now();
        final state = clinic.subscriptionStateAt(now);
        if (state != SubscriptionState.ended &&
            state != SubscriptionState.endingSoon) {
          return const SizedBox.shrink();
        }

        final colors = Theme.of(context).colorScheme;
        final ended = state == SubscriptionState.ended;
        // The owner's number, only when it is a number WhatsApp can open.
        final supportDigits =
            WhatsAppConfirmation.normalise(AppConstants.supportPhone);
        final dateFormat = DateFormat.yMMMEd(l.localeName);
        final end = clinic.subscriptionEndsAt;
        final accent = ended ? colors.error : Colors.orange.shade800;

        return Card(
          color: ended ? colors.errorContainer : null,
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      ended ? Icons.lock_outline : Icons.schedule_outlined,
                      color: accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ended
                            ? l.clinicSubscriptionEndedTitle
                            : l.clinicSubscriptionEndingSoonTitle(
                                clinic.daysLeftAt(now),
                              ),
                        style: TextStyle(
                          color: ended ? colors.onErrorContainer : null,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  ended
                      ? l.clinicSubscriptionEndedBody
                      : l.clinicSubscriptionEndingSoonBody(
                          end == null ? '' : dateFormat.format(end),
                        ),
                  style: TextStyle(
                    color: ended ? colors.onErrorContainer : null,
                  ),
                ),
                if (supportDigits != null) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => _openWhatsApp(supportDigits),
                      icon: const Icon(Icons.chat_outlined, size: 18),
                      label: Text(
                        l.clinicSubscriptionContact(AppConstants.supportPhone),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor:
                            ended ? colors.onErrorContainer : accent,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
