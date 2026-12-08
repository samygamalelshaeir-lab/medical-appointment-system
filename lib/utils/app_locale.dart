import 'package:flutter/widgets.dart';

/// Holds the language the user picked.
///
/// Any screen can switch it through [AppLocale.setLanguage]; the app rebuilds
/// with the new locale, which also flips the whole layout to right-to-left for
/// Arabic.
class AppLocale extends InheritedNotifier<ValueNotifier<Locale>> {
  const AppLocale({
    super.key,
    required ValueNotifier<Locale> controller,
    required super.child,
  }) : super(notifier: controller);

  static ValueNotifier<Locale> of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocale>();
    assert(scope != null, 'AppLocale is missing above this widget.');
    return scope!.notifier!;
  }

  static String languageCodeOf(BuildContext context) =>
      Localizations.localeOf(context).languageCode;

  static bool isArabic(BuildContext context) =>
      languageCodeOf(context) == 'ar';

  static void setLanguage(BuildContext context, String languageCode) {
    of(context).value = Locale(languageCode);
  }
}
