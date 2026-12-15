import '../core/constants/vocab.dart';
import '../core/utils/json_utils.dart';
import 'api_product.dart';
import 'local_product.dart';
import 'product_override.dart';

enum ProductSource { api, local }

/// What the screens show: ONE product made from either a [LocalProduct], or an [ApiProduct] plus its optional
/// [ProductOverride]. The originals are never modified; this is a read-only merged view.
class CatalogProduct {
  final String key;
  final ProductSource source;
  final String name;
  final String brand;

  /// A built-in category key (`cleanser`, `serum`, ...) or the name of a custom category.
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
  final bool isSeed;

  /// Fields edited locally on an API product (empty for local products and untouched API products).
  final Set<String> editedFields;

  /// The untouched API data, kept so the UI can show "original vs edited".
  final ApiProduct? original;

  const CatalogProduct({
    required this.key,
    required this.source,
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
    this.editedFields = const {},
    this.original,
  });

  bool get isApi => source == ProductSource.api;
  bool get isLocal => source == ProductSource.local;
  bool get hasOverride => editedFields.isNotEmpty;

  /// The id after the `api:` / `local:` prefix.
  String get rawId => key.substring(key.indexOf(':') + 1);

  factory CatalogProduct.fromLocal(LocalProduct p) => CatalogProduct(
    key: p.key,
    source: ProductSource.local,
    name: p.name,
    brand: p.brand,
    category: p.category,
    description: p.description,
    price: p.price,
    currency: p.currency,
    size: p.size,
    barcode: p.barcode,
    imageUrl: p.imageUrl,
    ingredients: p.ingredients,
    benefits: p.benefits,
    skinTypes: p.skinTypes,
    concerns: p.concerns,
    warnings: p.warnings,
    hidden: p.hidden,
    isSeed: p.isSeed,
  );

  /// Local values win, field by field; everything the override leaves null comes from the API.
  factory CatalogProduct.fromApi(ApiProduct api, [ProductOverride? o]) => CatalogProduct(
    key: 'api:${api.code}',
    source: ProductSource.api,
    name: o?.name ?? api.name,
    brand: o?.brand ?? api.firstBrand ?? '',
    category:
        o?.category ?? Vocab.classifyCategory('${api.categories ?? ''} ${api.categoryTags.join(' ')} ${api.name}'),
    description: o?.description ?? api.genericName,
    price: o?.price,
    currency: o?.currency ?? 'EGP',
    size: api.quantity,
    barcode: api.code,
    imageUrl: o?.imageUrl ?? api.imageUrl ?? api.imageSmallUrl,
    ingredients: o?.ingredients ?? parseIngredientText(api.ingredientsText),
    benefits: o?.benefits ?? const [],
    skinTypes: o?.skinTypes ?? const [],
    concerns: o?.concerns ?? const [],
    warnings: o?.warnings ?? const [],
    hidden: o?.hidden ?? false,
    editedFields: o?.editedFields ?? const {},
    original: api,
  );

  /// The step of a routine this product would normally be used for.
  String? get routineStep => Vocab.stepForCategory(category);

  /// A smaller image for lists and grids (falls back to the full image).
  String? get thumbnailUrl =>
      (isApi && !editedFields.contains('image')) ? (original?.imageSmallUrl ?? imageUrl) : imageUrl;
}

/// Builds the combined catalogue. If a local product uses the same barcode as an API product the local one wins,
/// so the same real-world product never appears twice.
List<CatalogProduct> mergeProducts({
  required Iterable<LocalProduct> locals,
  required Iterable<ApiProduct> api,
  required Map<String, ProductOverride> overrides,
}) {
  final localBarcodes = {
    for (final l in locals)
      if (l.barcode != null) l.barcode!,
  };
  return [
    for (final l in locals) CatalogProduct.fromLocal(l),
    for (final a in api)
      if (!localBarcodes.contains(a.code)) CatalogProduct.fromApi(a, overrides['api:${a.code}']),
  ];
}
