import 'constants.dart';

/// How the patient will attend: in the clinic, or as an online consultation.
///
/// A doctor publishes a slot with a type, and that type is only a default for
/// the patient: on a clinic slot the patient may still ask for an online
/// consultation, which is then recorded on the appointment and leaves the
/// slot's own type untouched. The reverse is not offered, because an online
/// slot exists for a video visit and the clinic has no room booked for it.
enum VisitMode { clinic, online }

/// The rules behind that switch, kept free of Flutter so they can be tested.
class BookingMode {
  const BookingMode._();

  /// The mode a booking starts on for a slot of this type.
  static VisitMode defaultForSlot({required bool slotIsOnline}) =>
      slotIsOnline ? VisitMode.online : VisitMode.clinic;

  /// Whether the patient may pick a mode at all. An online slot is fixed.
  static bool canChoose({required bool slotIsOnline}) => !slotIsOnline;

  /// The payment methods the app offers for a mode. An online consultation is
  /// paid to the doctor's Vodafone Cash number before the visit, so cash at
  /// the clinic is never offered for it.
  static List<String> paymentMethods(VisitMode mode) => mode == VisitMode.online
      ? const [AppConstants.paymentVodafoneCash]
      : const [
          AppConstants.paymentVodafoneCash,
          AppConstants.paymentCashAtClinic,
        ];

  /// The method to keep for a mode: the chosen one when it is still offered,
  /// otherwise the first the mode allows.
  static String paymentMethod(VisitMode mode, String chosen) =>
      paymentMethods(mode).contains(chosen)
          ? chosen
          : AppConstants.paymentVodafoneCash;

  /// An online appointment carries a video room link; a clinic visit does not.
  static bool needsMeetingLink(VisitMode mode) => mode == VisitMode.online;
}
