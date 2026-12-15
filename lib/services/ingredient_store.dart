import 'dart:convert';

import '../core/database/local_db.dart';
import '../core/utils/json_utils.dart';
import '../models/ingredient.dart';
import 'seed_data.dart';

class IngredientStore {
  final LocalDb db;

  IngredientStore(this.db);

  /// Adds the library entries that are missing. Existing entries (maybe edited by the admin) are never overwritten.
  Future<void> seedIfNeeded() async {
    for (final i in seedIngredients) {
      if (db.get(Boxes.ingredients, i.slug) == null) await save(i);
    }
  }

  List<Ingredient> all() {
    final list = [for (final json in db.values(Boxes.ingredients)) Ingredient.fromJson(asMap(jsonDecode(json)))]
        .where((i) => i.slug.isNotEmpty && i.nameEn.isNotEmpty)
        .toList();
    list.sort((a, b) {
      final bySort = a.sortOrder.compareTo(b.sortOrder);
      return bySort != 0 ? bySort : a.nameEn.compareTo(b.nameEn);
    });
    return list;
  }

  Future<void> save(Ingredient ingredient) =>
      db.put(Boxes.ingredients, ingredient.slug, jsonEncode(ingredient.toJson()));

  Future<void> delete(String slug) => db.delete(Boxes.ingredients, slug);
}
