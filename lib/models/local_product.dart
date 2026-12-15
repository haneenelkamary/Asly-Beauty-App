import '../core/utils/json_utils.dart';

/// A product created inside the app (seed data or added by the local admin). Stored in the local database.
class LocalProduct {
  final String id;
  final String name;
  final String brand;
  final String category;
  final String? description;
  final double? price;
  final String currency;
  final String? size;
  final String? barcode;
  final String? imageUrl;
  final List<String> ingredients;
  final List<String> benefits;
  final List<String> skinTypes;
  final List<String> concerns;
  final List<String> warnings;
  final bool hidden;

  /// True for the sample products shipped with the app (they are still editable and deletable).
  final bool isSeed;
  final int createdAt;
  final int updatedAt;

  const LocalProduct({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    this.description,
    this.price,
    this.currency = 'EGP',
    this.size,
    this.barcode,
    this.imageUrl,
    this.ingredients = const [],
    this.benefits = const [],
    this.skinTypes = const [],
    this.concerns = const [],
    this.warnings = const [],
    this.hidden = false,
    this.isSeed = false,
    this.createdAt = 0,
    this.updatedAt = 0,
  });

  String get key => 'local:$id';

  factory LocalProduct.fromJson(Map<String, dynamic> json) => LocalProduct(
    id: asString(json['id']) ?? '',
    name: asString(json['name']) ?? '',
    brand: asString(json['brand']) ?? '',
    category: asString(json['category']) ?? 'other',
    description: asString(json['description']),
    price: asDouble(json['price']),
    currency: asString(json['currency']) ?? 'EGP',
    size: asString(json['size']),
    barcode: asString(json['barcode']),
    imageUrl: cleanUrl(json['imageUrl']),
    ingredients: asStringList(json['ingredients']),
    benefits: asStringList(json['benefits']),
    skinTypes: asStringList(json['skinTypes']),
    concerns: asStringList(json['concerns']),
    warnings: asStringList(json['warnings']),
    hidden: asBool(json['hidden']),
    isSeed: asBool(json['isSeed']),
    createdAt: asInt(json['createdAt']) ?? 0,
    updatedAt: asInt(json['updatedAt']) ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'category': category,
    'description': description,
    'price': price,
    'currency': currency,
    'size': size,
    'barcode': barcode,
    'imageUrl': imageUrl,
    'ingredients': ingredients,
    'benefits': benefits,
    'skinTypes': skinTypes,
    'concerns': concerns,
    'warnings': warnings,
    'hidden': hidden,
    'isSeed': isSeed,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  LocalProduct copyWith({bool? hidden, int? updatedAt}) => LocalProduct(
    id: id,
    name: name,
    brand: brand,
    category: category,
    description: description,
    price: price,
    currency: currency,
    size: size,
    barcode: barcode,
    imageUrl: imageUrl,
    ingredients: ingredients,
    benefits: benefits,
    skinTypes: skinTypes,
    concerns: concerns,
    warnings: warnings,
    hidden: hidden ?? this.hidden,
    isSeed: isSeed,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
