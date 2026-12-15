import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/vocab.dart';
import '../core/network/api_exception.dart';
import '../models/api_product.dart';
import '../models/catalog_filters.dart';
import '../models/catalog_product.dart';
import '../models/local_product.dart';
import '../models/product_override.dart';
import 'core_providers.dart';

// ---------------------------------------------------------------------------------------------------------
// Database-backed state. Each notifier loads from the store in build() and writes through on every change.
// ---------------------------------------------------------------------------------------------------------

class LocalProductsNotifier extends Notifier<List<LocalProduct>> {
  @override
  List<LocalProduct> build() => ref.read(productStoreProvider).localProducts();

  Future<void> save(LocalProduct product) async {
    await ref.read(productStoreProvider).saveLocal(product);
    state = ref.read(productStoreProvider).localProducts();
  }

  Future<void> delete(String id) async {
    await ref.read(productStoreProvider).deleteLocal(id);
    state = ref.read(productStoreProvider).localProducts();
  }

  Future<void> setHidden(LocalProduct product, bool hidden) =>
      save(product.copyWith(hidden: hidden, updatedAt: DateTime.now().millisecondsSinceEpoch));
}

final localProductsProvider = NotifierProvider<LocalProductsNotifier, List<LocalProduct>>(LocalProductsNotifier.new);

class OverridesNotifier extends Notifier<Map<String, ProductOverride>> {
  @override
  Map<String, ProductOverride> build() => ref.read(productStoreProvider).overrides();

  Future<void> save(ProductOverride override) async {
    await ref.read(productStoreProvider).saveOverride(override);
    state = ref.read(productStoreProvider).overrides();
  }

  Future<void> remove(String key) async {
    await ref.read(productStoreProvider).deleteOverride(key);
    state = ref.read(productStoreProvider).overrides();
  }

  Future<void> setHidden(String key, bool hidden) {
    final current = state[key] ?? ProductOverride(key: key);
    return save(current.copyWith(hidden: hidden, updatedAt: DateTime.now().millisecondsSinceEpoch));
  }
}

final overridesProvider = NotifierProvider<OverridesNotifier, Map<String, ProductOverride>>(OverridesNotifier.new);

/// Every API product ever fetched on this device (barcode -> product). This is what makes the app work offline.
class ApiCacheNotifier extends Notifier<Map<String, ApiProduct>> {
  @override
  Map<String, ApiProduct> build() => ref.read(productStoreProvider).apiCache();

  Future<void> addAll(Iterable<ApiProduct> products) async {
    await ref.read(productStoreProvider).cacheApi(products);
    state = ref.read(productStoreProvider).apiCache();
  }

  Future<void> clear() async {
    await ref.read(productStoreProvider).clearApiCache();
    state = {};
  }
}

final apiCacheProvider = NotifierProvider<ApiCacheNotifier, Map<String, ApiProduct>>(ApiCacheNotifier.new);

class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.read(productStoreProvider).favorites();

  Future<void> toggle(String key) async {
    final store = ref.read(productStoreProvider);
    if (state.contains(key)) {
      await store.removeFavorite(key);
    } else {
      await store.addFavorite(key);
    }
    state = store.favorites();
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(FavoritesNotifier.new);

class CustomCategoriesNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => ref.read(productStoreProvider).customCategories();

  Future<void> add(String name) async {
    final next = [...state, name];
    await ref.read(productStoreProvider).saveCustomCategories(next);
    state = next;
  }

  Future<void> remove(String name) async {
    final next = [
      for (final c in state)
        if (c != name) c,
    ];
    await ref.read(productStoreProvider).saveCustomCategories(next);
    state = next;
  }
}

final customCategoriesProvider = NotifierProvider<CustomCategoriesNotifier, List<String>>(CustomCategoriesNotifier.new);

/// Built-in categories followed by the custom ones.
final allCategoriesProvider = Provider<List<String>>(
  (ref) => [...Vocab.categories, ...ref.watch(customCategoriesProvider)],
);

// ---------------------------------------------------------------------------------------------------------
// Merged catalogue (API + local + overrides)
// ---------------------------------------------------------------------------------------------------------

/// Every product the app knows: local products and all cached API products, each with its overrides applied.
final knownProductsProvider = Provider<List<CatalogProduct>>((ref) {
  return mergeProducts(
    locals: ref.watch(localProductsProvider),
    api: ref.watch(apiCacheProvider).values,
    overrides: ref.watch(overridesProvider),
  );
});

/// Same as [knownProductsProvider] without the products the admin hid.
final visibleProductsProvider = Provider<List<CatalogProduct>>((ref) {
  return [
    for (final p in ref.watch(knownProductsProvider))
      if (!p.hidden) p,
  ];
});

/// One product by key (`local:<id>` or `api:<barcode>`); null when it no longer exists.
final productByKeyProvider = Provider.family<CatalogProduct?, String>((ref, key) {
  for (final p in ref.watch(knownProductsProvider)) {
    if (p.key == key) return p;
  }
  return null;
});

// ---------------------------------------------------------------------------------------------------------
// Explore: filters + paginated Open Beauty Facts results
// ---------------------------------------------------------------------------------------------------------

class CatalogFiltersNotifier extends Notifier<CatalogFilters> {
  @override
  CatalogFilters build() => const CatalogFilters();

  void setQuery(String value) => state = state.copyWith(query: value);

  void setCategory(String? value) =>
      state = value == null ? state.copyWith(clearCategory: true) : state.copyWith(category: value);

  void setSkinType(String? value) =>
      state = value == null ? state.copyWith(clearSkinType: true) : state.copyWith(skinType: value);

  void setSource(SourceFilter value) => state = state.copyWith(source: value);

  void setOnlyWithIngredients(bool value) => state = state.copyWith(onlyWithIngredients: value);

  void setSort(CatalogSort value) => state = state.copyWith(sort: value);

  void reset() => state = const CatalogFilters();
}

final catalogFiltersProvider = NotifierProvider<CatalogFiltersNotifier, CatalogFilters>(CatalogFiltersNotifier.new);

class ApiCatalogState {
  final List<ApiProduct> items;
  final bool loading;
  final bool loadingMore;
  final bool loadMoreFailed;
  final ApiException? error;
  final int page;
  final bool hasMore;
  final int? total;

  /// True when [items] are the products saved on this device instead of a fresh server response.
  final bool fromCache;

  const ApiCatalogState({
    this.items = const [],
    this.loading = false,
    this.loadingMore = false,
    this.loadMoreFailed = false,
    this.error,
    this.page = 0,
    this.hasMore = false,
    this.total,
    this.fromCache = false,
  });

  ApiCatalogState copyWith({
    List<ApiProduct>? items,
    bool? loading,
    bool? loadingMore,
    bool? loadMoreFailed,
    ApiException? error,
    bool clearError = false,
    int? page,
    bool? hasMore,
    int? total,
    bool? fromCache,
  }) => ApiCatalogState(
    items: items ?? this.items,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    error: clearError ? null : (error ?? this.error),
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    total: total ?? this.total,
    fromCache: fromCache ?? this.fromCache,
  );
}

/// Loads Open Beauty Facts pages (first page, load more, refresh). On failure the products saved on the device
/// are shown instead, and nothing is deleted from the cache.
class ApiCatalogNotifier extends Notifier<ApiCatalogState> {
  CancelToken? _cancelToken;
  int _generation = 0; // answers of outdated requests are ignored

  @override
  ApiCatalogState build() {
    ref.listen(catalogFiltersProvider.select((f) => f.apiTerm), (previous, next) {
      if (previous != next) reload();
    });
    ref.onDispose(() {
      _generation++;
      _cancelToken?.cancel();
    });
    Future.microtask(reload);
    return ApiCatalogState(items: ref.read(apiCacheProvider).values.toList(), loading: true, fromCache: true);
  }

  String get _term => ref.read(catalogFiltersProvider).apiTerm;

  /// (Re)loads the first page. Used on start, on retry, on pull-to-refresh and when the search term changes.
  Future<void> reload() async {
    _cancelToken?.cancel();
    final token = _cancelToken = CancelToken();
    final generation = ++_generation;
    state = state.copyWith(loading: true, loadingMore: false, loadMoreFailed: false, clearError: true);
    try {
      final page = await ref.read(obfServiceProvider).searchProducts(query: _term, page: 1, cancelToken: token);
      if (generation != _generation) return;
      await ref.read(apiCacheProvider.notifier).addAll(page.products);
      state = ApiCatalogState(items: page.products, page: 1, hasMore: page.hasMore, total: page.count);
    } on ApiException catch (e) {
      if (generation != _generation || e.kind == ApiErrorKind.cancelled) return;
      state = ApiCatalogState(items: ref.read(apiCacheProvider).values.toList(), error: e, fromCache: true);
    }
  }

  /// Loads the next page and appends it (pagination).
  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore || state.fromCache) return;
    final generation = _generation;
    state = state.copyWith(loadingMore: true, loadMoreFailed: false);
    try {
      final next = state.page + 1;
      final page = await ref.read(obfServiceProvider).searchProducts(query: _term, page: next);
      if (generation != _generation) return;
      await ref.read(apiCacheProvider.notifier).addAll(page.products);
      final known = {for (final p in state.items) p.code};
      state = state.copyWith(
        items: [
          ...state.items,
          for (final p in page.products)
            if (!known.contains(p.code)) p,
        ],
        loadingMore: false,
        page: next,
        hasMore: page.hasMore,
      );
    } on ApiException {
      if (generation != _generation) return;
      state = state.copyWith(loadingMore: false, loadMoreFailed: true);
    }
  }

  /// Fetches one product by barcode (the "refresh" button of the detail screen). Throws [ApiException].
  Future<bool> refreshProduct(String code) async {
    final fresh = await ref.read(obfServiceProvider).getProduct(code);
    if (fresh == null) return false;
    await ref.read(apiCacheProvider.notifier).addAll([fresh]);
    state = state.copyWith(items: [for (final p in state.items) p.code == code ? fresh : p]);
    return true;
  }
}

final apiCatalogProvider = NotifierProvider<ApiCatalogNotifier, ApiCatalogState>(ApiCatalogNotifier.new);

/// The products Explore shows before filtering: local products + the current API items (with overrides).
final catalogProductsProvider = Provider<List<CatalogProduct>>((ref) {
  return mergeProducts(
    locals: ref.watch(localProductsProvider),
    api: ref.watch(apiCatalogProvider.select((s) => s.items)),
    overrides: ref.watch(overridesProvider),
  );
});

final filteredCatalogProvider = Provider<List<CatalogProduct>>((ref) {
  return applyFilters(ref.watch(catalogProductsProvider), ref.watch(catalogFiltersProvider));
});

// ---------------------------------------------------------------------------------------------------------
// Comparison (up to three products, kept in memory for the session)
// ---------------------------------------------------------------------------------------------------------

class CompareNotifier extends Notifier<List<String>> {
  static const maxProducts = 3;

  @override
  List<String> build() => const [];

  bool get isFull => state.length >= maxProducts;

  /// Adds or removes [key]. Returns false when the list is full and the product was not added.
  bool toggle(String key) {
    if (state.contains(key)) {
      state = [
        for (final k in state)
          if (k != key) k,
      ];
      return true;
    }
    if (isFull) return false;
    state = [...state, key];
    return true;
  }

  void remove(String key) => state = [
    for (final k in state)
      if (k != key) k,
  ];

  void clear() => state = const [];
}

final compareProvider = NotifierProvider<CompareNotifier, List<String>>(CompareNotifier.new);
