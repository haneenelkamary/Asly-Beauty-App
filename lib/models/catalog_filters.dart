import '../core/constants/vocab.dart';
import 'catalog_product.dart';

enum CatalogSort { relevance, nameAsc, nameDesc, priceAsc, priceDesc }

enum SourceFilter { all, local, api }

/// The search / filter / sort choices of the Explore screen.
class CatalogFilters {
  final String query;
  final String? category;
  final String? skinType;
  final SourceFilter source;
  final bool onlyWithIngredients;
  final CatalogSort sort;

  const CatalogFilters({
    this.query = '',
    this.category,
    this.skinType,
    this.source = SourceFilter.all,
    this.onlyWithIngredients = false,
    this.sort = CatalogSort.relevance,
  });

  /// The words sent to Open Beauty Facts: the typed query plus the keyword of the selected category.
  String get apiTerm {
    final words = [query.trim(), Vocab.categorySearchTerms[category] ?? ''].where((w) => w.isNotEmpty);
    return words.join(' ');
  }

  int get activeFilterCount =>
      (category != null ? 1 : 0) +
      (skinType != null ? 1 : 0) +
      (source != SourceFilter.all ? 1 : 0) +
      (onlyWithIngredients ? 1 : 0);

  bool get isDefault => query.trim().isEmpty && activeFilterCount == 0 && sort == CatalogSort.relevance;

  CatalogFilters copyWith({
    String? query,
    String? category,
    bool clearCategory = false,
    String? skinType,
    bool clearSkinType = false,
    SourceFilter? source,
    bool? onlyWithIngredients,
    CatalogSort? sort,
  }) => CatalogFilters(
    query: query ?? this.query,
    category: clearCategory ? null : (category ?? this.category),
    skinType: clearSkinType ? null : (skinType ?? this.skinType),
    source: source ?? this.source,
    onlyWithIngredients: onlyWithIngredients ?? this.onlyWithIngredients,
    sort: sort ?? this.sort,
  );
}

/// Applies the filters and the sort order. Pure function, so it is easy to unit test.
List<CatalogProduct> applyFilters(List<CatalogProduct> products, CatalogFilters f) {
  final q = f.query.trim().toLowerCase();
  final result = products.where((p) {
    if (p.hidden) return false;
    if (f.source == SourceFilter.local && !p.isLocal) return false;
    if (f.source == SourceFilter.api && !p.isApi) return false;
    if (f.category != null && p.category != f.category) return false;
    if (f.skinType != null && !p.skinTypes.contains(f.skinType)) return false;
    if (f.onlyWithIngredients && p.ingredients.isEmpty) return false;
    if (q.isNotEmpty) {
      final haystack = '${p.name} ${p.brand} ${p.category} ${p.ingredients.join(' ')}'.toLowerCase();
      if (!q.split(RegExp(r'\s+')).every(haystack.contains)) return false;
    }
    return true;
  }).toList();

  int byPrice(CatalogProduct a, CatalogProduct b, {required bool ascending}) {
    final pa = a.price;
    final pb = b.price;
    if (pa == null && pb == null) return 0;
    if (pa == null) return 1; // unpriced products always last
    if (pb == null) return -1;
    return ascending ? pa.compareTo(pb) : pb.compareTo(pa);
  }

  switch (f.sort) {
    case CatalogSort.relevance:
      break;
    case CatalogSort.nameAsc:
      result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    case CatalogSort.nameDesc:
      result.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
    case CatalogSort.priceAsc:
      result.sort((a, b) => byPrice(a, b, ascending: true));
    case CatalogSort.priceDesc:
      result.sort((a, b) => byPrice(a, b, ascending: false));
  }
  return result;
}
