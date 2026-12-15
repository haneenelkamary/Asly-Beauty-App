import 'package:asly_beauty/app/localization/strings_ar.dart';
import 'package:asly_beauty/app/localization/strings_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English and Arabic have exactly the same keys', () {
    expect(arStrings.keys.toSet().difference(enStrings.keys.toSet()), isEmpty);
    expect(enStrings.keys.toSet().difference(arStrings.keys.toSet()), isEmpty);
  });

  test('placeholders match between languages', () {
    final placeholder = RegExp(r'\{\d\}');
    for (final key in enStrings.keys) {
      final en = placeholder.allMatches(enStrings[key]!).map((m) => m.group(0)).toSet();
      final ar = placeholder.allMatches(arStrings[key]!).map((m) => m.group(0)).toSet();
      expect(ar, en, reason: 'placeholders differ for "$key"');
    }
  });

  test('no empty translations', () {
    expect(enStrings.values.any((v) => v.trim().isEmpty), isFalse);
    expect(arStrings.values.any((v) => v.trim().isEmpty), isFalse);
  });
}
