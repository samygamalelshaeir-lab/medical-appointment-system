import '../models/time_slot_model.dart';

/// One patient's place in a doctor's day.
class TurnPlace {
  /// When this patient is expected to be seen.
  final DateTime turnTime;

  /// 1 for the first patient of the day.
  final int position;

  const TurnPlace({required this.turnTime, required this.position});

  /// How many patients are seen before this one.
  int get ahead => position > 1 ? position - 1 : 0;
}

/// The day a slot or an appointment belongs to, as a plain date.
DateTime dayOf(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);

/// A stable key for one day, so a delay recorded today is not applied to
/// tomorrow's queue.
String dayKey(DateTime moment) =>
    '${moment.year.toString().padLeft(4, '0')}-'
    '${moment.month.toString().padLeft(2, '0')}-'
    '${moment.day.toString().padLeft(2, '0')}';

/// The patients of one day, in the order they will be seen.
List<TimeSlotModel> bookedQueue(List<TimeSlotModel> daySlots) {
  return daySlots.where((slot) => slot.isBooked).toList()
    ..sort((a, b) => a.startTime.compareTo(b.startTime));
}

/// Works out where one booked slot stands in the doctor's day.
///
/// A patient's turn is their booked slot plus the delay the doctor recorded
/// for that day, and their place is their position in the day's booked queue.
/// The numbers are worked out from the doctor's public slots and profile, so
/// the patient's phone and the doctor's dashboard always agree, and a delay
/// moves every patient still to be seen by exactly the delay.
TurnPlace? turnPlaceFor({
  required List<TimeSlotModel> daySlots,
  required String slotId,
  int delayMinutes = 0,
}) {
  final queue = bookedQueue(daySlots);
  for (var i = 0; i < queue.length; i++) {
    if (queue[i].id != slotId) continue;
    return TurnPlace(
      turnTime: queue[i].startTime.add(Duration(minutes: delayMinutes)),
      position: i + 1,
    );
  }
  return null;
}

/// The delay that applies to [day]: a delay recorded for another day is over.
int delayForDay({required String delayDate, required int delayMinutes, required DateTime day}) {
  return delayDate == dayKey(day) ? delayMinutes : 0;
}
