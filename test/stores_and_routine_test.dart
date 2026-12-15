import 'package:asly_beauty/core/database/local_db.dart';
import 'package:asly_beauty/models/api_product.dart';
import 'package:asly_beauty/models/catalog_product.dart';
import 'package:asly_beauty/models/journal_entry.dart';
import 'package:asly_beauty/models/product_override.dart';
import 'package:asly_beauty/models/routine.dart';
import 'package:asly_beauty/models/skin_profile.dart';
import 'package:asly_beauty/services/ingredient_store.dart';
import 'package:asly_beauty/services/journal_store.dart';
import 'package:asly_beauty/services/product_store.dart';
import 'package:asly_beauty/services/routine_engine.dart';
import 'package:asly_beauty/services/routine_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('local database stores (in-memory database)', () {
    late MemoryLocalDb db;
    late ProductStore products;

    setUp(() async {
      db = MemoryLocalDb();
      products = ProductStore(db);
      await products.seedIfNeeded();
    });

    test('seed runs once and a deleted sample product does not come back', () async {
      expect(products.localProducts().length, 9);
      await products.deleteLocal('seed-cerave-am-spf');
      await products.seedIfNeeded();
      expect(products.localProducts().length, 8);
    });

    test('API cache, overrides and favorites persist and can be removed', () async {
      await products.cacheApi([const ApiProduct(code: '123', name: 'Test')]);
      expect(products.apiCache()['123']!.fetchedAt, greaterThan(0));
      await products.saveOverride(const ProductOverride(key: 'api:123', price: 5));
      expect(products.overrides()['api:123']!.price, 5);
      await products.saveOverride(const ProductOverride(key: 'api:123'));
      expect(products.overrides(), isEmpty);
      await products.addFavorite('api:123');
      expect(products.favorites(), {'api:123'});
      await products.removeFavorite('api:123');
      expect(products.favorites(), isEmpty);
    });

    test('routines, questionnaire and journal round trip', () async {
      final routines = RoutineStore(db);
      await routines.saveProfile(const SkinProfile(skinType: 'dry', sensitivity: 'high', concerns: ['dryness']));
      expect(routines.profile()!.skinType, 'dry');
      await routines.save(
        const Routine(
          id: 'r1',
          name: 'Mine',
          steps: [RoutineStep(id: 's', period: 'am', stepType: 'cleanser', productKey: 'local:x')],
        ),
      );
      expect(routines.routines().single.steps.single.productKey, 'local:x');
      final journal = JournalStore(db);
      await journal.save(const JournalEntry(id: 'e1', date: 1, title: 'Day one', rating: 4));
      expect(journal.entries().single.title, 'Day one');
      await journal.delete('e1');
      expect(journal.entries(), isEmpty);
    });
  });

  group('routine engine', () {
    late List<CatalogProduct> products;
    late IngredientStore library;

    setUp(() async {
      final db = MemoryLocalDb();
      await ProductStore(db).seedIfNeeded();
      await IngredientStore(db).seedIfNeeded();
      library = IngredientStore(db);
      products = [for (final p in ProductStore(db).localProducts()) CatalogProduct.fromLocal(p)];
    });

    String nameOf(List<RoutineStep> steps, String period, String type) {
      final key = steps.firstWhere((s) => s.period == period && s.stepType == type).productKey;
      return products.where((p) => p.key == key).map((p) => p.name).firstOrNull ?? '-';
    }

    test('full routine for oily, acne-prone skin follows the rules', () {
      const profile = SkinProfile(
        skinType: 'oily',
        sensitivity: 'low',
        concerns: ['acne', 'excess_oil'],
        routineSize: 'full',
      );
      final r = RoutineEngine.generate(profile: profile, products: products, library: library.all());
      expect(r.steps.where((s) => s.period == 'am').length, 4);
      expect(r.steps.where((s) => s.period == 'pm').length, 3);
      expect(nameOf(r.steps, 'pm', 'treatment'), contains('Salicylic'));
      expect(nameOf(r.steps, 'am', 'treatment'), isNot(contains(RegExp('Salicylic|Glycolic|Retinol'))));
      expect(r.steps.where((s) => s.stepType == 'sunscreen').every((s) => s.period == 'am'), isTrue);
      expect(r.notes.any((n) => n.code == 'sun_protection'), isTrue);
      expect(r.notes.any((n) => n.code == 'disclaimer'), isTrue);
    });

    test('avoided ingredients exclude products and sensitive skin gets a patch-test note', () {
      const profile = SkinProfile(
        skinType: 'dry',
        sensitivity: 'high',
        concerns: ['dryness'],
        avoidTerms: ['niacinamide'],
      );
      final r = RoutineEngine.generate(profile: profile, products: products, library: library.all());
      expect(nameOf(r.steps, 'am', 'cleanser'), isNot(contains('Foaming')));
      expect(r.notes.any((n) => n.code == 'patch_test'), isTrue);
    });

    test('a retinoid with an acid is flagged, and a missing sunscreen is reported', () {
      final retinol = products.firstWhere((p) => p.name.contains('Retinol'));
      final acid = products.firstWhere((p) => p.name.contains('Salicylic'));
      final notes = RoutineEngine.check(
        steps: [
          RoutineStep(id: 'a', period: 'pm', stepType: 'treatment', productKey: retinol.key),
          RoutineStep(id: 'b', period: 'am', stepType: 'treatment', productKey: acid.key),
        ],
        products: products,
        library: library.all(),
      );
      expect(notes.any((n) => n.code == 'conflict_retinoid_acid'), isTrue);
      expect(notes.any((n) => n.code == 'sun_protection_missing'), isTrue);
    });

    test('products without recorded skin type or concern are never recommended', () {
      const bare = CatalogProduct(
        key: 'api:9',
        source: ProductSource.api,
        name: 'Bare',
        brand: '',
        category: 'cleanser',
        ingredients: ['Aqua'],
      );
      const profile = SkinProfile(skinType: 'normal', sensitivity: 'low', concerns: ['dryness']);
      final r = RoutineEngine.generate(profile: profile, products: [bare], library: library.all());
      expect(r.steps.every((s) => s.productKey == null), isTrue);
    });
  });
}
