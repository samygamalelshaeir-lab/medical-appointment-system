import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/patient_notification_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

/// The messages the patient has received: a freed slot, or a new turn time
/// after the doctor recorded a delay.
///
/// Only the facts are stored, so each line is written here in the language the
/// patient is reading.
class PatientUpdates extends StatelessWidget {
  final String patientId;

  const PatientUpdates({super.key, required this.patientId});

  String _body(
    PatientNotificationModel notification,
    AppLocalizations l,
    DateFormat dateFormat,
    DateFormat timeFormat,
  ) {
    final start = notification.startAt;
    final day = start == null ? '' : dateFormat.format(start);
    final time = start == null ? '' : timeFormat.format(start);

    switch (notification.kind) {
      case AppConstants.notificationTurnTime:
        return l.turnTimeUpdated(
          notification.doctorName,
          day,
          time,
          notification.position,
        );
      case AppConstants.notificationSlotOffer:
        {
          final offer =
              l.slotOfferBody(notification.doctorName, '$day $time');
          final expiresAt = notification.expiresAt;
          return expiresAt == null
              ? offer
              : '$offer ${l.offerAcceptsBy(timeFormat.format(expiresAt))}';
        }
      case AppConstants.notificationWaitingJoined:
        return l.waitingPosition(notification.position);
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);
    final service = FirestoreService();

    return StreamBuilder<List<PatientNotificationModel>>(
      stream: service.patientNotifications(patientId),
      builder: (context, snapshot) {
        final notifications = snapshot.data ?? [];
        if (notifications.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_active_outlined, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        l.updatesTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...notifications.take(4).map((notification) {
                    final body = _body(notification, l, dateFormat, timeFormat);
                    if (body.isEmpty) return const SizedBox.shrink();
                    return InkWell(
                      onTap: notification.read
                          ? null
                          : () => service.markNotificationRead(notification.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              notification.read
                                  ? Icons.circle_outlined
                                  : Icons.circle,
                              size: 10,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                body,
                                style: TextStyle(
                                  fontWeight: notification.read
                                      ? FontWeight.normal
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
