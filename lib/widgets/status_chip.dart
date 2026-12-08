import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/appointment_model.dart';

/// Shows where a booking stands: waiting for the doctor, accepted, completed,
/// cancelled or rejected.
class AppointmentStatusChip extends StatelessWidget {
  final AppointmentModel appointment;

  const AppointmentStatusChip({super.key, required this.appointment});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    late final String label;
    late final Color background;
    late final Color foreground;

    if (appointment.isCancelled) {
      label = appointment.isRejected ? l.statusRejected : l.statusCancelled;
      background = scheme.errorContainer;
      foreground = scheme.onErrorContainer;
    } else if (appointment.isCompleted) {
      label = l.statusCompleted;
      background = scheme.surfaceContainerHighest;
      foreground = scheme.onSurfaceVariant;
    } else if (appointment.isPendingApproval) {
      label = l.statusPending;
      background = scheme.tertiaryContainer;
      foreground = scheme.onTertiaryContainer;
    } else {
      label = l.statusAccepted;
      background = scheme.primaryContainer;
      foreground = scheme.onPrimaryContainer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
