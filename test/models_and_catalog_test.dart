import 'dart:convert';

import 'package:asly_beauty/core/utils/json_utils.dart';
import 'package:asly_beauty/models/api_product.dart';
import 'package:asly_beauty/models/catalog_filters.dart';
import 'package:asly_beauty/models/catalog_product.dart';
import 'package:asly_beauty/models/local_product.dart';
import 'package:asly_beauty/models/product_override.dart';
import 'package:flutter_test/flutter_test.dart';

// A hand-written response shaped like the documented Open Beauty Facts search result, with the kinds of
// problems real data has: missing fields, null values, wrong types, a product without a barcode.
const _sample = '''
{"count":"57","page":1,"page_size":24,"products":[
  {"code":"123","product_name":"Test Cream","brands":"Acme, Other","categories":"Cosmetics, Face care, Moisturizers",
   "ingredients_text":"Aqua, Glycerin, Parfum (Fragrance, Perfume)","image_front_small_url":"http://example.org/s.jpg"},
  {"code":"456"},
  {"product_name":"No code"},
  {"code":789,"product_name":null,"generic_name":"Generic only","image_front_url":42,"categories_tags":"oops"},
  "garbage"]}
''';

ApiPage _page() => ApiPage.fromJson(jsonDecode(_sample) as Map<String, dynamic>, page: 1, pageSize: 24);

void main() {
  group('Open Beauty Facts parsing', () {
    test('keeps only usable products and tolerates wrong types', () {
      final page = _page();
      expect(page.products.map((p) => p.code), ['123', '789']);
      expect(page.products[1].name, 'Generic only');
      expect(page.products[1].imageUrl, isNull);
      expect(page.products[1].categoryTags, isEmpty);
    });

    test('total count and pagination', () {
      final page = _page();
      expect(page.count, 57);
      expect(page.hasMore, isTrue);
      const last = ApiPage(
        products: [ApiProduct(code: '1', name: 'x')],
        count: 30,
        page: 2,
        pageSize: 24,
      );
      expect(last.hasMore, isFalse);
    });

    test('image links are upgraded to https and junk is rejected', () {
      expect(_page().products.first.imageSmallUrl, 'https://example.org/s.jpg');
      expect(cleanUrl('javascript:alert(1)'), isNull);
      expect(cleanUrl('not a url'), isNull);
    });

    test('ingredient text is split on commas outside brackets', () {
      expect(parseIngredientText('Aqua, Glycerin, Parfum (Fragrance, Perfume); _Milk_'), [
        'Aqua',
        'Glycerin',
        'Parfum (Fragrance, Perfume)',
        'Milk',
      ]);
      expect(parseIngredientText(null), isEmpty);
    });

    test('cache round trip keeps the data', () {
      final original = _page().products.first.stamped(1234);
      final copy = ApiProduct.fromJson(jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>);
      expect(copy.name, original.name);
      expect(copy.fetchedAt, 1234);
      expect(copy.ingredientsText, original.ingredientsText);
    });
  });

  group('API products + local overrides', () {
    final api = _page().products.first;

    test('an API product never gets invented data', () {
      final p = CatalogProduct.fromApi(api);
      expect(p.price, isNull);
      expect(p.benefits, isEmpty);
      expect(p.skinTypes, isEmpty);
      expect(p.category, 'moisturizer');
      expect(p.hasOverride, isFalse);
    });

    test('override fills gaps and leaves the original untouched', () {
      const o = ProductOverride(key: 'api:123', price: 99, skinTypes: ['dry'], benefits: ['Soft skin']);
      final p = CatalogProduct.fromApi(api, o);
      expect(p.price, 99);
      expect(p.skinTypes, ['dry']);
      expect(p.name, 'Test Cream');
      expect(p.original!.name, 'Test Cream');
      expect(p.editedFields, {'price', 'skinTypes', 'benefits'});
    });

    test('empty override is detected', () => expect(const ProductOverride(key: 'api:1').isEmpty, isTrue));

    test('a local product with the same barcode replaces the API one (no duplicates)', () {
      const local = LocalProduct(id: 'a', name: 'Mine', brand: 'B', category: 'serum', barcode: '123');
      final merged = mergeProducts(locals: [local], api: [api], overrides: const {});
      expect(merged.length, 1);
      expect(merged.single.isLocal, isTrue);
    });
  });

  group('filters and sorting', () {
    final products = [
      const CatalogProduct(
        key: 'local:1',
        source: ProductSource.local,
        name: 'Beta Serum',
        brand: 'X',
        category: 'serum',
        price: 20,
        skinTypes: ['oily'],
      ),
      const CatalogProduct(
        key: 'local:2',
        source: ProductSource.local,
        name: 'Alpha Cleanser',
        brand: 'Y',
        category: 'cleanser',
        price: 10,
      ),
      const CatalogProduct(
        key: 'api:3',
        source: ProductSource.api,
        name: 'Gamma Cream',
        brand: 'Z',
        category: 'moisturizer',
        ingredients: ['Aqua'],
      ),
      const CatalogProduct(
        key: 'local:4',
        source: ProductSource.local,
        name: 'Hidden',
        brand: 'Z',
        category: 'serum',
        hidden: true,
      ),
    ];

    test('hidden products never appear', () => expect(applyFilters(products, const CatalogFilters()).length, 3));

    test('search, category, skin type and source filters really filter', () {
      expect(applyFilters(products, const CatalogFilters(query: 'cream')).map((p) => p.key), ['api:3']);
      expect(applyFilters(products, const CatalogFilters(category: 'serum')).map((p) => p.key), ['local:1']);
      expect(applyFilters(products, const CatalogFilters(skinType: 'oily')).map((p) => p.key), ['local:1']);
      expect(applyFilters(products, const CatalogFilters(source: SourceFilter.api)).map((p) => p.key), ['api:3']);
      expect(applyFilters(products, const CatalogFilters(onlyWithIngredients: true)).map((p) => p.key), ['api:3']);
    });

    test('sorting puts unpriced products last', () {
      expect(applyFilters(products, const CatalogFilters(sort: CatalogSort.priceAsc)).map((p) => p.key), [
        'local:2',
        'local:1',
        'api:3',
      ]);
      expect(applyFilters(products, const CatalogFilters(sort: CatalogSort.priceDesc)).map((p) => p.key), [
        'local:1',
        'local:2',
        'api:3',
      ]);
      expect(applyFilters(products, const CatalogFilters(sort: CatalogSort.nameAsc)).first.name, 'Alpha Cleanser');
    });

    test('the API search term combines query and category keyword', () {
      expect(const CatalogFilters(query: 'niacinamide', category: 'serum').apiTerm, 'niacinamide serum');
      expect(const CatalogFilters().apiTerm, '');
    });
  });
}
