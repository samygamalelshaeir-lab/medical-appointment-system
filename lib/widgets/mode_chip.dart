import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Small badge that says whether a slot is an online consultation or a visit
/// to the clinic. Used on the doctor's profile, the slot list and the
/// appointment cards.
class ModeChip extends StatelessWidget {
  final bool isOnline;
  final bool compact;

  const ModeChip({super.key, required this.isOnline, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final background =
        isOnline ? scheme.secondaryContainer : scheme.surfaceContainerHighest;
    final foreground =
        isOnline ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOnline ? Icons.videocam_outlined : Icons.local_hospital_outlined,
            size: 14,
            color: foreground,
          ),
          const SizedBox(width: 6),
          Text(
            isOnline
                ? (compact ? l.onlineBadgeShort : l.onlineConsultation)
                : (compact ? l.inClinicBadgeShort : l.inClinicVisit),
            style: TextStyle(fontSize: 12, color: foreground),
          ),
        ],
      ),
    );
  }
}
