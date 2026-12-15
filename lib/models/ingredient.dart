import '../core/utils/json_utils.dart';

/// One entry of the ingredient library. The English text is the original glossary; Arabic text is optional.
class Ingredient {
  final String slug;
  final String nameEn;
  final String nameAr;
  final List<String> aliases;
  final String? mainFunctionEn;
  final String? mainFunctionAr;
  final String? precautionsEn;
  final String? precautionsAr;
  final String? commonUses;
  final String? benefits;

  /// Classification used by the routine rules: retinoid, aha, bha, benzoyl_peroxide (or null).
  final String? activeClass;

  /// fragrance or denatured_alcohol (or null).
  final String? irritantClass;
  final int sortOrder;
  final bool isCustom;

  /// True when an admin changed the text of a built-in entry.
  final bool edited;

  const Ingredient({
    required this.slug,
    required this.nameEn,
    this.nameAr = '',
    this.aliases = const [],
    this.mainFunctionEn,
    this.mainFunctionAr,
    this.precautionsEn,
    this.precautionsAr,
    this.commonUses,
    this.benefits,
    this.activeClass,
    this.irritantClass,
    this.sortOrder = 999,
    this.isCustom = false,
    this.edited = false,
  });

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
    slug: asString(json['slug']) ?? '',
    nameEn: asString(json['nameEn']) ?? '',
    nameAr: asString(json['nameAr']) ?? '',
    aliases: asStringList(json['aliases']),
    mainFunctionEn: asString(json['mainFunctionEn']),
    mainFunctionAr: asString(json['mainFunctionAr']),
    precautionsEn: asString(json['precautionsEn']),
    precautionsAr: asString(json['precautionsAr']),
    commonUses: asString(json['commonUses']),
    benefits: asString(json['benefits']),
    activeClass: asString(json['activeClass']),
    irritantClass: asString(json['irritantClass']),
    sortOrder: asInt(json['sortOrder']) ?? 999,
    isCustom: asBool(json['isCustom']),
    edited: asBool(json['edited']),
  );

  Map<String, dynamic> toJson() => {
    'slug': slug,
    'nameEn': nameEn,
    'nameAr': nameAr,
    'aliases': aliases,
    'mainFunctionEn': mainFunctionEn,
    'mainFunctionAr': mainFunctionAr,
    'precautionsEn': precautionsEn,
    'precautionsAr': precautionsAr,
    'commonUses': commonUses,
    'benefits': benefits,
    'activeClass': activeClass,
    'irritantClass': irritantClass,
    'sortOrder': sortOrder,
    'isCustom': isCustom,
    'edited': edited,
  };

  /// Name in the given language code ("ar" falls back to English when no Arabic name exists).
  String name(String lang) => lang == 'ar' && nameAr.isNotEmpty ? nameAr : nameEn;

  String? mainFunction(String lang) =>
      lang == 'ar' && (mainFunctionAr ?? '').isNotEmpty ? mainFunctionAr : mainFunctionEn;

  String? precautions(String lang) => lang == 'ar' && (precautionsAr ?? '').isNotEmpty ? precautionsAr : precautionsEn;

  /// True if [text] (one product ingredient such as "Aqua" or "Sodium Hyaluronate") names this library entry.
  bool matches(String text) {
    final t = text.toLowerCase();
    if (t.contains(nameEn.toLowerCase().split(' (').first)) return true;
    return aliases.any((a) => a.isNotEmpty && t.contains(a.toLowerCase()));
  }
}
