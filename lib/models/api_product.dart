import '../core/utils/json_utils.dart';

/// A product exactly as Open Beauty Facts describes it. Never edited by the app:
/// local corrections live in [ProductOverride] instead.
///
/// Fields come from the documented product fields of the Open Food Facts API family
/// (code, product_name, brands, categories, ingredients_text, image_*_url, quantity, ...).
/// Every field is optional on the server, so each one is parsed defensively.
class ApiProduct {
  final String code;
  final String name;
  final String? brands;
  final String? categories;
  final List<String> categoryTags;
  final String? ingredientsText;
  final String? imageUrl;
  final String? imageSmallUrl;
  final String? quantity;
  final String? genericName;
  final int fetchedAt;

  const ApiProduct({
    required this.code,
    required this.name,
    this.brands,
    this.categories,
    this.categoryTags = const [],
    this.ingredientsText,
    this.imageUrl,
    this.imageSmallUrl,
    this.quantity,
    this.genericName,
    this.fetchedAt = 0,
  });

  factory ApiProduct.fromJson(Map<String, dynamic> json) {
    final name = asString(json['product_name']) ?? asString(json['product_name_en']) ?? asString(json['generic_name']);
    return ApiProduct(
      code: asString(json['code']) ?? asString(json['_id']) ?? '',
      name: name ?? '',
      brands: asString(json['brands']),
      categories: asString(json['categories']),
      categoryTags: asStringList(json['categories_tags']),
      ingredientsText: asString(json['ingredients_text']) ?? asString(json['ingredients_text_en']),
      imageUrl: cleanUrl(json['image_front_url']) ?? cleanUrl(json['image_url']),
      imageSmallUrl: cleanUrl(json['image_front_small_url']) ?? cleanUrl(json['image_small_url']),
      quantity: asString(json['quantity']),
      genericName: asString(json['generic_name']),
      fetchedAt: asInt(json['fetched_at']) ?? 0,
    );
  }

  /// Same keys as the API, plus `fetched_at`, so cached copies are parsed by [ApiProduct.fromJson] too.
  Map<String, dynamic> toJson() => {
    'code': code,
    'product_name': name,
    'brands': brands,
    'categories': categories,
    'categories_tags': categoryTags,
    'ingredients_text': ingredientsText,
    'image_front_url': imageUrl,
    'image_front_small_url': imageSmallUrl,
    'quantity': quantity,
    'generic_name': genericName,
    'fetched_at': fetchedAt,
  };

  /// Products without a barcode or a name cannot be shown or cached.
  bool get isUsable => code.isNotEmpty && name.isNotEmpty;

  String? get firstBrand {
    final text = brands;
    if (text == null) return null;
    final first = text.split(',').first.trim();
    return first.isEmpty ? null : first;
  }

  ApiProduct stamped(int millis) => ApiProduct(
    code: code,
    name: name,
    brands: brands,
    categories: categories,
    categoryTags: categoryTags,
    ingredientsText: ingredientsText,
    imageUrl: imageUrl,
    imageSmallUrl: imageSmallUrl,
    quantity: quantity,
    genericName: genericName,
    fetchedAt: millis,
  );
}

/// One page of search results.
class ApiPage {
  final List<ApiProduct> products;
  final int count;
  final int page;
  final int pageSize;

  const ApiPage({required this.products, required this.count, required this.page, required this.pageSize});

  factory ApiPage.fromJson(Map<String, dynamic> json, {required int page, required int pageSize}) {
    final raw = json['products'];
    final products = <ApiProduct>[
      if (raw is List)
        for (final item in raw)
          if (item is Map) ApiProduct.fromJson(asMap(item)),
    ].where((p) => p.isUsable).toList();
    return ApiPage(
      products: products,
      count: asInt(json['count']) ?? products.length,
      page: asInt(json['page']) ?? page,
      pageSize: asInt(json['page_size']) ?? pageSize,
    );
  }

  /// `count` is the total number of matches (not of this page), so more pages exist while we have not reached it.
  bool get hasMore => products.isNotEmpty && page * pageSize < count;
}
