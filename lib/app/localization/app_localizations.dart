import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'strings_ar.dart';
import 'strings_en.dart';

/// Hand-written localization: two maps (English, Arabic) and a lookup. Missing Arabic keys fall back to English,
/// and `test/localization_test.dart` checks that both maps have exactly the same keys.
class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  static const supportedLocales = [Locale('en'), Locale('ar')];
  static const delegate = _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ?? const AppLocalizations(Locale('en'));

  String get lang => locale.languageCode;
  bool get isArabic => lang == 'ar';

  /// Looks up [key] and replaces `{0}`, `{1}`... with [args].
  String t(String key, [List<Object?> args = const []]) {
    var text = (isArabic ? arStrings[key] : enStrings[key]) ?? enStrings[key] ?? key;
    for (var i = 0; i < args.length; i++) {
      text = text.replaceAll('{$i}', '${args[i]}');
    }
    return text;
  }
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => const ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) => SynchronousFuture(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension LocalizedContext on BuildContext {
  String t(String key, [List<Object?> args = const []]) => AppLocalizations.of(this).t(key, args);

  /// 'en' or 'ar'.
  String get lang => AppLocalizations.of(this).lang;

  bool get isArabic => AppLocalizations.of(this).isArabic;
}
