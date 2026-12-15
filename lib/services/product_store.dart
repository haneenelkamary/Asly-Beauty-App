import 'dart:convert';

import '../core/database/local_db.dart';
import '../core/utils/json_utils.dart';
import '../models/api_product.dart';
import '../models/local_product.dart';
import '../models/product_override.dart';
import 'seed_data.dart';

/// All local database operations for products: local products, overrides of API products,
/// the offline cache of API products, favorites and custom categories.
class ProductStore {
  final LocalDb db;

  ProductStore(this.db);

  static const _seededKey = 'seeded_products_v1';
  static const _categoriesKey = 'custom_categories';

  Map<String, dynamic> _decode(String json) => asMap(jsonDecode(json));

  // ---- seed ----------------------------------------------------------------------------------------------

  /// Writes the sample products on the very first launch only, so a product the admin deletes never comes back.
  Future<void> seedIfNeeded() async {
    if (db.get(Boxes.meta, _seededKey) != null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final p in seedProducts) {
      await saveLocal(LocalProduct.fromJson({...p.toJson(), 'createdAt': now, 'updatedAt': now}));
    }
    await db.put(Boxes.meta, _seededKey, '1');
  }

  // ---- local products ------------------------------------------------------------------------------------

  List<LocalProduct> localProducts() {
    final list = [for (final json in db.values(Boxes.products)) LocalProduct.fromJson(_decode(json))]
        .where((p) => p.id.isNotEmpty && p.name.isNotEmpty)
        .toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<void> saveLocal(LocalProduct product) => db.put(Boxes.products, product.id, jsonEncode(product.toJson()));

  Future<void> deleteLocal(String id) => db.delete(Boxes.products, id);

  // ---- overrides -----------------------------------------------------------------------------------------

  Map<String, ProductOverride> overrides() {
    final result = <String, ProductOverride>{};
    for (final json in db.values(Boxes.overrides)) {
      final o = ProductOverride.fromJson(_decode(json));
      if (o.key.isNotEmpty) result[o.key] = o;
    }
    return result;
  }

  Future<void> saveOverride(ProductOverride o) async {
    if (o.isEmpty) return deleteOverride(o.key);
    await db.put(Boxes.overrides, o.key, jsonEncode(o.toJson()));
  }

  Future<void> deleteOverride(String key) => db.delete(Boxes.overrides, key);

  // ---- API cache -----------------------------------------------------------------------------------------

  Map<String, ApiProduct> apiCache() {
    final result = <String, ApiProduct>{};
    for (final json in db.values(Boxes.apiCache)) {
      final p = ApiProduct.fromJson(_decode(json));
      if (p.isUsable) result[p.code] = p;
    }
    return result;
  }

  Future<void> cacheApi(Iterable<ApiProduct> products) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final p in products) {
      await db.put(Boxes.apiCache, p.code, jsonEncode(p.stamped(now).toJson()));
    }
  }

  Future<void> clearApiCache() => db.clear(Boxes.apiCache);

  // ---- favorites -----------------------------------------------------------------------------------------

  Set<String> favorites() {
    final keys = <String>{};
    for (final json in db.values(Boxes.favorites)) {
      final key = asString(_decode(json)['key']);
      if (key != null) keys.add(key);
    }
    return keys;
  }

  Future<void> addFavorite(String key) =>
      db.put(Boxes.favorites, key, jsonEncode({'key': key, 'at': DateTime.now().millisecondsSinceEpoch}));

  Future<void> removeFavorite(String key) => db.delete(Boxes.favorites, key);

  // ---- custom categories ---------------------------------------------------------------------------------

  List<String> customCategories() {
    final json = db.get(Boxes.meta, _categoriesKey);
    return json == null ? const [] : asStringList(jsonDecode(json));
  }

  Future<void> saveCustomCategories(List<String> names) => db.put(Boxes.meta, _categoriesKey, jsonEncode(names));
}
