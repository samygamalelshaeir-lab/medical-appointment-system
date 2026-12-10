import '../models/waiting_entry_model.dart';

/// The rules for the window a waiting-list offer stays open.
///
/// The patient needs time to see the offer and answer it, and the clinic needs
/// the appointment to still be worth having when they do. So an offer lasts
/// the shorter of a fixed reply time and the time left before the appointment,
/// and a slot that starts too soon is not offered at all.
class WaitingOffer {
  const WaitingOffer._();

  /// How long a patient has to answer an offer.
  static const Duration replyTime = Duration(minutes: 30);

  /// How long before the appointment an offer must leave the patient to get to
  /// the clinic.
  static const Duration travelTime = Duration(minutes: 15);

  /// When an offer made at [now] for a slot starting at [slotStart] lapses, or
  /// null when the slot starts too soon to offer it to anybody.
  static DateTime? expiryFor({
    required DateTime now,
    required DateTime slotStart,
  }) {
    final latest = slotStart.subtract(travelTime);
    final replyBy = now.add(replyTime);
    final expiry = replyBy.isBefore(latest) ? replyBy : latest;
    return expiry.isAfter(now) ? expiry : null;
  }

  /// When [entry]'s offer lapses. An offer stored before the deadline was kept
  /// falls back to the reply time counted from the moment it was made.
  static DateTime? deadlineOf(WaitingEntryModel entry) {
    return entry.offerExpiresAt ?? entry.offeredAt?.add(replyTime);
  }

  /// True while [entry]'s offer can still be taken at [now].
  static bool isOpen(WaitingEntryModel entry, DateTime now) {
    final deadline = deadlineOf(entry);
    return entry.isOffered && deadline != null && deadline.isAfter(now);
  }

  /// True when [entry] holds an offer that has run out of time.
  static bool hasLapsed(WaitingEntryModel entry, DateTime now) {
    return entry.isOffered && !isOpen(entry, now);
  }
}
