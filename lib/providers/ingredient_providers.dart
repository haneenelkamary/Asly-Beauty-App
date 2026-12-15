import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ingredient.dart';
import 'core_providers.dart';

class IngredientsNotifier extends Notifier<List<Ingredient>> {
  @override
  List<Ingredient> build() => ref.read(ingredientStoreProvider).all();

  Future<void> save(Ingredient ingredient) async {
    await ref.read(ingredientStoreProvider).save(ingredient);
    state = ref.read(ingredientStoreProvider).all();
  }

  Future<void> delete(String slug) async {
    await ref.read(ingredientStoreProvider).delete(slug);
    state = ref.read(ingredientStoreProvider).all();
  }
}

final ingredientsProvider = NotifierProvider<IngredientsNotifier, List<Ingredient>>(IngredientsNotifier.new);

final ingredientBySlugProvider = Provider.family<Ingredient?, String>((ref, slug) {
  for (final i in ref.watch(ingredientsProvider)) {
    if (i.slug == slug) return i;
  }
  return null;
});
