import '../l10n/gen/app_localizations.dart';
import 'constants.dart';

/// The payment method in the language the reader is using.
///
/// [AppConstants.paymentMethodLabel] returns the stored English name, which is
/// right for logs and wrong inside a sentence the patient reads. Every screen
/// that puts the method in a sentence uses this instead, so an Arabic screen
/// never shows "Cash at the clinic" in the middle of Arabic text.
String paymentMethodLabelOf(AppLocalizations l, String method) {
  switch (method) {
    case AppConstants.paymentVodafoneCash:
      return l.vodafoneCash;
    case AppConstants.paymentCashAtClinic:
      return l.cashAtClinic;
    default:
      return AppConstants.paymentMethodLabel(method);
  }
}
