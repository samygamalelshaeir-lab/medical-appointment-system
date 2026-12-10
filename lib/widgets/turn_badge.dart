import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../services/firestore_service.dart';
import '../utils/queue_status.dart';
import '../utils/turn_queue.dart';

/// The patient's own turn: when they are expected, their place in the doctor's
/// line and, once the clinic has started, roughly how long is left.
///
/// The clinic drives the line from its own app: it starts the day and calls the
/// next patient as each visit ends. The wait is the patients still ahead times
/// the average visit the doctor set, so it follows the clinic's real pace
/// rather than the clock, and it stays silent until the clinic has started.
class TurnBadge extends StatefulWidget {
  final String doctorId;
  final DateTime dateTime;
  final int position;

  const TurnBadge({
    super.key,
    required this.doctorId,
    required this.dateTime,
    this.position = 0,
  });

  @override
  State<TurnBadge> createState() => _TurnBadgeState();
}

class _TurnBadgeState extends State<TurnBadge> {
  final _service = FirestoreService();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return StreamBuilder<DoctorModel?>(
      stream: _service.doctorStream(widget.doctorId),
      builder: (context, snapshot) {
        final doctor = snapshot.data;
        final delay = doctor == null
            ? 0
            : delayForDay(
                delayDate: doctor.delayDate,
                delayMinutes: doctor.delayMinutes,
                day: widget.dateTime,
              );
        final today = dayKey(widget.dateTime) == dayKey(DateTime.now());
        final status = queueStatusFor(
          position: widget.position,
          serving: today && doctor != null && doctor.queueDay == dayKey(DateTime.now())
              ? doctor.queueServing
              : 0,
          averageMinutes: doctor?.averageVisitMinutes ?? 15,
        );
        return _badge(context, l, delay, status, today);
      },
    );
  }

  Widget _badge(
    BuildContext context,
    AppLocalizations l,
    int delay,
    QueueStatus status,
    bool today,
  ) {
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);
    final turn = widget.dateTime.add(Duration(minutes: delay));
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule, color: scheme.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.yourTurn(
                    dateFormat.format(turn),
                    timeFormat.format(turn),
                  ),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
                if (status.isNumbered && today) ...[
                  const SizedBox(height: 2),
                  Text(
                    _line(l, status),
                    style: TextStyle(color: scheme.onSecondaryContainer),
                  ),
                ] else if (status.isNumbered) ...[
                  const SizedBox(height: 2),
                  Text(
                    l.yourPlace(status.position),
                    style: TextStyle(color: scheme.onSecondaryContainer),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _line(AppLocalizations l, QueueStatus status) {
    if (!status.started) return l.patientLineNotStarted(status.position);
    if (status.isTurn) return l.patientLineTurn;
    if (status.passed) return l.patientLinePassed;
    final ahead = l.patientLineAhead(status.position, status.ahead);
    final wait = status.wait;
    return wait == null ? ahead : '$ahead · ${l.patientLineWait(wait.inMinutes)}';
  }
}
