/// Where a patient stands in the doctor's line right now.
///
/// The clinic drives this: it starts the day and then calls the next patient
/// as each visit ends, so [serving] is a place the clinic chose, not a guess
/// from the clock. The wait is the number of patients still ahead times the
/// average visit the doctor set, and it is only offered once the clinic has
/// actually started, because before that nobody can say when the first patient
/// goes in.
class QueueStatus {
  /// The patient's place in the day, 1 for the first patient. 0 means the
  /// clinic has not numbered the day yet.
  final int position;

  /// The place the clinic is seeing right now. 0 means the day has not started.
  final int serving;

  /// Minutes the doctor says a visit usually takes.
  final int averageMinutes;

  const QueueStatus({
    required this.position,
    required this.serving,
    required this.averageMinutes,
  });

  bool get isNumbered => position > 0;

  bool get started => serving > 0;

  /// The clinic is with this patient now.
  bool get isTurn => isNumbered && started && serving == position;

  /// The clinic has already called a later place, so this patient's number has
  /// gone by without being marked as seen.
  bool get passed => isNumbered && started && serving > position;

  /// Patients still to be seen before this one.
  int get ahead {
    if (!isNumbered) return 0;
    if (!started) return position - 1;
    final remaining = position - serving - 1;
    return remaining > 0 ? remaining : 0;
  }

  /// A rough wait, or null when there is nothing honest to say: the clinic has
  /// not started, this patient is already being seen, or no one is ahead.
  Duration? get wait {
    if (!started || isTurn || passed) return null;
    if (ahead <= 0) return null;
    return Duration(minutes: ahead * averageMinutes);
  }
}

/// Works out where [position] stands against the clinic's [serving] place.
QueueStatus queueStatusFor({
  required int position,
  required int serving,
  required int averageMinutes,
}) {
  return QueueStatus(
    position: position,
    serving: serving,
    averageMinutes: averageMinutes > 0 ? averageMinutes : 15,
  );
}
