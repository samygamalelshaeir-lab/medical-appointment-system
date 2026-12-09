import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../services/firestore_service.dart';
import '../utils/turn_queue.dart';

/// The patient's own turn: the exact time they are expected and how many
/// patients are ahead of them.
///
/// The time is the booked slot plus the delay the doctor recorded for that day,
/// which the doctor's public profile carries, so it moves as soon as the doctor
/// taps "I am 30 minutes late". The place in the queue is numbered by the
/// doctor's app, which is the side that can see the whole queue.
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
  int _delay = 0;

  @override
  void initState() {
    super.initState();
    _loadDelay();
  }

  Future<void> _loadDelay() async {
    try {
      final doctor = await _service.doctorOnce(widget.doctorId);
      if (!mounted || doctor == null) return;
      setState(() {
        _delay = delayForDay(
          delayDate: doctor.delayDate,
          delayMinutes: doctor.delayMinutes,
          day: widget.dateTime,
        );
      });
    } catch (_) {
      // The booked time still stands; the badge shows it without a delay.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);
    final turn = widget.dateTime.add(Duration(minutes: _delay));
    final position = widget.position;
    final ahead = position > 1 ? position - 1 : 0;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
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
                if (position > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    ahead == 0
                        ? l.youAreNext
                        : '${l.yourPlace(position)} · ${l.aheadOfYou(ahead)}',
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
}
