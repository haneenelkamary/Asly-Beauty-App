import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/routes.dart';
import '../../providers/settings_providers.dart';

import '../../app/localization/app_localizations.dart';
import '../../core/constants/vocab.dart';
import '../../core/utils/error_text.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/product_widgets.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/state_views.dart';
import '../../models/catalog_filters.dart';
import '../../providers/product_providers.dart';

/// The main catalogue: local products and Open Beauty Facts products in grid or list view.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(catalogFiltersProvider).query;
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) {
        ref.read(apiCatalogProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Waits until the user stops typing before the filter (and the API request) changes.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ref.read(catalogFiltersProvider.notifier).setQuery(value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    // A search typed on the Home screen arrives through the filters provider.
    ref.listen(catalogFiltersProvider.select((f) => f.query), (previous, next) {
      if (_search.text.trim() != next) _search.text = next;
    });
    final filters = ref.watch(catalogFiltersProvider);
    final products = ref.watch(filteredCatalogProvider);
    final api = ref.watch(apiCatalogProvider);
    final catalogView = ref.watch(catalogViewProvider);
    final width = MediaQuery.sizeOf(context).width;

    Widget content;
    if (products.isEmpty && api.loading) {
      content = const LoadingView();
    } else if (products.isEmpty && api.error != null) {
      content = ErrorStateView(
        message: apiErrorText(context, api.error!),
        onRetry: () => ref.read(apiCatalogProvider.notifier).reload(),
      );
    } else if (products.isEmpty) {
      content = EmptyStateView(
        icon: Icons.search_off,
        title: context.t('no_products_found'),
        message: context.t('no_products_hint'),
        actionLabel: filters.isDefault ? null : context.t('reset_filters'),
        onAction: () {
          _search.clear();
          ref.read(catalogFiltersProvider.notifier).reset();
        },
      );
    } else {
      content = CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (catalogView == 'grid')
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                gridDelegate: productGridDelegate(width),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => ProductCard(
                    product: products[i],
                    heroTag: 'explore-${products[i].key}',
                  ),
                  childCount: products.length,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ProductTile(
                        product: products[i],
                        onTap: () => context.push(
                          Routes.product(products[i].key),
                        ),
                        trailing: FavoriteButton(
                          productKey: products[i].key,
                          filled: false,
                        ),
                      ),
                    ),
                  ),
                  childCount: products.length,
                ),
              ),
            ),
          SliverToBoxAdapter(child: _Footer(shown: products.length)),
        ],
      );
    }

    return PageScaffold(
      title: context.t('nav_explore'),
      actions: [
        IconButton(
          tooltip: context.t('refresh'),
          icon: const Icon(Icons.refresh),
          onPressed: () => ref.read(apiCatalogProvider.notifier).reload(),
        ),
        const _ViewToggle(),
        const _SortMenu(),
        _FilterButton(count: filters.activeFilterCount),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.t('search_hint'),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          ref.read(catalogFiltersProvider.notifier).setQuery('');
                        },
                      ),
              ),
            ),
          ),
          const _CategoryBar(),
          if (api.loading && products.isNotEmpty)
            const Padding(padding: EdgeInsets.only(top: 4), child: LinearProgressIndicator(minHeight: 2)),
          if (api.error != null && products.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: InfoBanner(
                warning: true,
                icon: Icons.cloud_off,
                message: '${apiErrorText(context, api.error!)} ${context.t('showing_saved')}',
                actionLabel: context.t('retry'),
                onAction: () => ref.read(apiCatalogProvider.notifier).reload(),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(apiCatalogProvider.notifier).reload(),
              child: content is CustomScrollView
                  ? content
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [SizedBox(height: 420, child: content)],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Toggles the catalogue between the default grid and compact list layouts.
class _ViewToggle extends ConsumerWidget {
  const _ViewToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(catalogViewProvider);
    final isGrid = view == 'grid';

    return IconButton(
      tooltip: isGrid ? 'Switch to list view' : 'Switch to grid view',
      icon: Icon(isGrid ? Icons.view_list : Icons.grid_view),
      onPressed: () {
        ref.read(catalogViewProvider.notifier).toggle();
      },
    );
  }
}

class _CategoryBar extends ConsumerWidget {
  const _CategoryBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(catalogFiltersProvider.select((f) => f.category));
    final categories = ref.watch(allCategoriesProvider);
    final notifier = ref.read(catalogFiltersProvider.notifier);
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ChoiceChip(
              label: Text(context.t('all')),
              selected: selected == null,
              onSelected: (_) => notifier.setCategory(null),
            ),
          ),
          for (final c in categories)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(categoryLabel(context, c)),
                selected: selected == c,
                onSelected: (_) => notifier.setCategory(selected == c ? null : c),
              ),
            ),
        ],
      ),
    );
  }
}

class _SortMenu extends ConsumerWidget {
  const _SortMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(catalogFiltersProvider.select((f) => f.sort));
    return PopupMenuButton<CatalogSort>(
      tooltip: context.t('sort'),
      icon: const Icon(Icons.sort),
      initialValue: current,
      onSelected: (v) => ref.read(catalogFiltersProvider.notifier).setSort(v),
      itemBuilder: (context) => [
        for (final s in CatalogSort.values) PopupMenuItem(value: s, child: Text(context.t('sort_${s.name}'))),
      ],
    );
  }
}

class _FilterButton extends StatelessWidget {
  final int count;

  const _FilterButton({required this.count});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.t('filters'),
      icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.tune)),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (_) => const _FilterSheet(),
      ),
    );
  }
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(catalogFiltersProvider);
    final notifier = ref.read(catalogFiltersProvider.notifier);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('filters'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Text(context.t('filter_source'), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<SourceFilter>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: SourceFilter.all, label: Text(context.t('all'))),
                ButtonSegment(value: SourceFilter.local, label: Text(context.t('source_local'))),
                ButtonSegment(value: SourceFilter.api, label: Text(context.t('source_api'))),
              ],
              selected: {f.source},
              onSelectionChanged: (s) => notifier.setSource(s.first),
            ),
            const SizedBox(height: 16),
            Text(context.t('filter_skin_type'), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(context.t('filter_skin_type_hint'), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in Vocab.skinTypes)
                  ChoiceChip(
                    label: Text(labelOf(context, 'skin_', s)),
                    selected: f.skinType == s,
                    onSelected: (on) => notifier.setSkinType(on ? s : null),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.t('filter_with_ingredients')),
              value: f.onlyWithIngredients,
              onChanged: notifier.setOnlyWithIngredients,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: notifier.reset, child: Text(context.t('reset_filters'))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.t('done'))),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// End of the grid: result count, "load more" (pagination) and its error state.
class _Footer extends ConsumerWidget {
  final int shown;

  const _Footer({required this.shown});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(apiCatalogProvider);
    final notifier = ref.read(apiCatalogProvider.notifier);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            api.total == null
                ? context.t('results_count', [shown])
                : context.t('results_count_total', [shown, api.total]),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (api.loadingMore)
            const CircularProgressIndicator()
          else if (api.loadMoreFailed)
            InfoBanner(
              warning: true,
              icon: Icons.cloud_off,
              message: context.t('load_more_failed'),
              actionLabel: context.t('retry'),
              onAction: notifier.loadMore,
            )
          else if (api.hasMore && !api.fromCache)
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(180, 44)),
              onPressed: notifier.loadMore,
              child: Text(context.t('load_more')),
            ),
        ],
      ),
    );
  }
}
