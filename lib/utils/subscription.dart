/// The clinic subscription: one paid month, switched on by hand by the app
/// owner when the clinic's Vodafone Cash transfer arrives.
///
/// The app never takes money and never charges anything. It knows one fact:
/// the day the clinic's paid month ends. Everything else in this file is
/// arithmetic on that date, kept in one place so the app, the admin screen
/// and the tests all read the same rules.
library;

/// Where a clinic stands with its subscription at a given moment.
enum SubscriptionState {
  /// No end date recorded at all. A clinic created before subscriptions
  /// existed stays open, and the admin screen shows it as unset.
  notSet,

  /// More than [ClinicSubscription.warningWindow] of paid time left.
  active,

  /// Paid time ends within [ClinicSubscription.warningWindow].
  endingSoon,

  /// The end date has passed.
  ended,
}

/// One paid month for one clinic, and the arithmetic that goes with it.
class ClinicSubscription {
  const ClinicSubscription._();

  /// One paid month.
  static const Duration month = Duration(days: 30);

  /// How long before the end the screens start warning.
  static const Duration warningWindow = Duration(days: 7);

  /// The end date a clinic gets when it is switched on today.
  static DateTime endsAtFor(DateTime start) => start.add(month);

  /// Where a renewal counts from.
  ///
  /// A clinic that still has paid days keeps them, so renewing early never
  /// costs the clinic the days it already bought. A clinic that has run out
  /// starts again from today, so the days it was off are not given back.
  static DateTime renewalStart({
    required DateTime now,
    DateTime? currentEnd,
  }) {
    if (currentEnd != null && currentEnd.isAfter(now)) return currentEnd;
    return now;
  }

  /// The end date a renewal lands on.
  static DateTime renewalEnd({
    required DateTime now,
    DateTime? currentEnd,
  }) =>
      renewalStart(now: now, currentEnd: currentEnd).add(month);

  /// Whole days of paid time left, rounded up, and never negative. The last
  /// day of a subscription reads as 1, not 0.
  static int daysLeft({required DateTime now, required DateTime end}) {
    final left = end.difference(now);
    if (left.isNegative || left == Duration.zero) return 0;
    return (left.inMinutes / Duration.minutesPerDay).ceil();
  }

  /// The state of a clinic whose paid month ends at [end].
  static SubscriptionState stateOf({
    required DateTime now,
    DateTime? end,
  }) {
    if (end == null) return SubscriptionState.notSet;
    if (!end.isAfter(now)) return SubscriptionState.ended;
    if (end.difference(now) <= warningWindow) {
      return SubscriptionState.endingSoon;
    }
    return SubscriptionState.active;
  }

  /// True while patients can still book with this clinic. An unset end date
  /// counts as open, so a clinic that predates subscriptions is never cut off
  /// by surprise.
  static bool isOpen({required DateTime now, DateTime? end}) =>
      stateOf(now: now, end: end) != SubscriptionState.ended;
}
