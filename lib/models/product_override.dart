import '../core/utils/json_utils.dart';

/// Local corrections for ONE Open Beauty Facts product. A null field means "no override: use the API value".
/// For the list fields, null is "not overridden" and an empty list means "deliberately empty".
class ProductOverride {
  /// Product key, always `api:<barcode>`.
  final String key;
  final String? name;
  final String? brand;
  final String? category;
  final String? description;
  final double? price;
  final String? currency;
  final String? imageUrl;
  final List<String>? ingredients;
  final List<String>? benefits;
  final List<String>? skinTypes;
  final List<String>? concerns;
  final List<String>? warnings;
  final bool hidden;
  final int updatedAt;

  const ProductOverride({
    required this.key,
    this.name,
    this.brand,
    this.category,
    this.description,
    this.price,
    this.currency,
    this.imageUrl,
    this.ingredients,
    this.benefits,
    this.skinTypes,
    this.concerns,
    this.warnings,
    this.hidden = false,
    this.updatedAt = 0,
  });

  factory ProductOverride.fromJson(Map<String, dynamic> json) => ProductOverride(
    key: asString(json['key']) ?? '',
    name: asString(json['name']),
    brand: asString(json['brand']),
    category: asString(json['category']),
    description: asString(json['description']),
    price: asDouble(json['price']),
    currency: asString(json['currency']),
    imageUrl: cleanUrl(json['imageUrl']),
    ingredients: asStringListOrNull(json['ingredients']),
    benefits: asStringListOrNull(json['benefits']),
    skinTypes: asStringListOrNull(json['skinTypes']),
    concerns: asStringListOrNull(json['concerns']),
    warnings: asStringListOrNull(json['warnings']),
    hidden: asBool(json['hidden']),
    updatedAt: asInt(json['updatedAt']) ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'key': key,
    'name': name,
    'brand': brand,
    'category': category,
    'description': description,
    'price': price,
    'currency': currency,
    'imageUrl': imageUrl,
    'ingredients': ingredients,
    'benefits': benefits,
    'skinTypes': skinTypes,
    'concerns': concerns,
    'warnings': warnings,
    'hidden': hidden,
    'updatedAt': updatedAt,
  };

  /// Names of the fields that carry a local value (shown as "edited locally" in the UI).
  Set<String> get editedFields => {
    if (name != null) 'name',
    if (brand != null) 'brand',
    if (category != null) 'category',
    if (description != null) 'description',
    if (price != null) 'price',
    if (imageUrl != null) 'image',
    if (ingredients != null) 'ingredients',
    if (benefits != null) 'benefits',
    if (skinTypes != null) 'skinTypes',
    if (concerns != null) 'concerns',
    if (warnings != null) 'warnings',
  };

  /// An override that changes nothing and is not hidden can be deleted instead of stored.
  bool get isEmpty => editedFields.isEmpty && !hidden;

  ProductOverride copyWith({bool? hidden, int? updatedAt}) => ProductOverride(
    key: key,
    name: name,
    brand: brand,
    category: category,
    description: description,
    price: price,
    currency: currency,
    imageUrl: imageUrl,
    ingredients: ingredients,
    benefits: benefits,
    skinTypes: skinTypes,
    concerns: concerns,
    warnings: warnings,
    hidden: hidden ?? this.hidden,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
