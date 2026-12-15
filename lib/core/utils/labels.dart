import 'package:flutter/widgets.dart';

import '../../app/localization/app_localizations.dart';

/// Localized label of a vocabulary key. [prefix] is `skin_`, `concern_`, `step_`, `level_`, `habit_`, `obs_`...
/// A key without a translation (for example the name of a custom category) is shown as it is.
String labelOf(BuildContext context, String prefix, String key) {
  final lookup = '$prefix$key';
  final text = context.t(lookup);
  return text == lookup ? key : text;
}

String categoryLabel(BuildContext context, String key) => labelOf(context, 'cat_', key);

/// `key -> label` pairs for the chip pickers.
List<MapEntry<String, String>> optionsOf(BuildContext context, String prefix, List<String> keys) => [
  for (final key in keys) MapEntry(key, labelOf(context, prefix, key)),
];
