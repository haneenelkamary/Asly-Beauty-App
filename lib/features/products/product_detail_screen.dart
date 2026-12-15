import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/error_text.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/product_image.dart';
import '../../core/widgets/product_widgets.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../models/catalog_product.dart';
import '../../models/ingredient.dart';
import '../../providers/ingredient_providers.dart';
import '../../providers/product_providers.dart';
import '../../providers/settings_providers.dart';

class ProductDetailScreen extends ConsumerWidget {
  final String productKey;

  /// Hero tag of the tapped card (null when the screen was not opened from the Explore grid).
  final String? heroTag;

  const ProductDetailScreen({super.key, required this.productKey, this.heroTag});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(productByKeyProvider(productKey));
    if (product == null) {
      return PageScaffold(
        title: context.t('product_details'),
        body: EmptyStateView(icon: Icons.search_off, title: context.t('product_not_found')),
      );
    }
    final library = ref.watch(ingredientsProvider);
    final isAdmin = ref.watch(adminSessionProvider);

    return PageScaffold(
      title: context.t('product_details'),
      actions: [
        if (isAdmin)
          IconButton(
            tooltip: context.t('admin_edit'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(Routes.adminProduct(product.key)),
          ),
        FavoriteButton(productKey: product.key, filled: false),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final image = _Image(product: product, heroTag: heroTag);
              final info = _Info(product: product);
              if (constraints.maxWidth < 760) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [image, const SizedBox(height: 16), info],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: image),
                  const SizedBox(width: 24),
                  Expanded(flex: 6, child: info),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          _Sections(product: product, library: library),
          SectionHeader(title: context.t('related_products')),
          _Related(product: product),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Image extends StatelessWidget {
  final CatalogProduct product;
  final String? heroTag;

  const _Image({required this.product, required this.heroTag});

  @override
  Widget build(BuildContext context) {
    Widget image = ProductImage(url: product.imageUrl, fit: BoxFit.contain);
    if (heroTag != null) image = Hero(tag: heroTag!, child: image);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(borderRadius: BorderRadius.circular(20), child: image),
        ),
      ),
    );
  }
}

class _Info extends ConsumerWidget {
  final CatalogProduct product;

  const _Info({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final inCompare = ref.watch(compareProvider.select((c) => c.contains(product.key)));
    final isFavorite = ref.watch(favoritesProvider.select((f) => f.contains(product.key)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            SourceBadge(product: product),
            TagBadge(label: categoryLabel(context, product.category)),
            if (product.hidden) TagBadge(label: context.t('hidden'), icon: Icons.visibility_off_outlined),
          ],
        ),
        const SizedBox(height: 10),
        Text(product.name, style: theme.textTheme.headlineSmall),
        if (product.brand.isNotEmpty)
          Text(product.brand, style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 10),
        Text(
          product.price == null ? context.t('price_unavailable') : formatPrice(product.price!, product.currency),
          style: theme.textTheme.titleLarge?.copyWith(
            color: product.price == null ? scheme.onSurfaceVariant : scheme.primary,
          ),
        ),
        if (product.size != null) Text(context.t('size_value', [product.size])),
        if (product.barcode != null)
          Text(context.t('barcode_value', [product.barcode]), style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
              onPressed: () => ref.read(favoritesProvider.notifier).toggle(product.key),
              icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
              label: Text(isFavorite ? context.t('remove_favorite') : context.t('add_favorite')),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
              onPressed: () => _toggleCompare(context, ref),
              icon: Icon(inCompare ? Icons.check : Icons.compare_arrows),
              label: Text(inCompare ? context.t('remove_compare') : context.t('add_compare')),
            ),
            if (product.isApi)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                onPressed: () => _refresh(context, ref),
                icon: const Icon(Icons.sync),
                label: Text(context.t('refresh_from_api')),
              ),
          ],
        ),
      ],
    );
  }

  void _toggleCompare(BuildContext context, WidgetRef ref) {
    final inCompare = ref.read(compareProvider).contains(product.key);
    final ok = ref.read(compareProvider.notifier).toggle(product.key);
    if (!ok) {
      showSnack(context, context.t('compare_full'));
      return;
    }
    if (inCompare) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.t('added_to_compare')),
          action: SnackBarAction(label: context.t('open'), onPressed: () => context.go(Routes.discoverTab('compare'))),
        ),
      );
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      final found = await ref.read(apiCatalogProvider.notifier).refreshProduct(product.rawId);
      if (context.mounted) showSnack(context, found ? context.t('refreshed') : context.t('not_found_online'));
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, apiErrorText(context, e));
    }
  }
}

class _Sections extends StatelessWidget {
  final CatalogProduct product;
  final List<Ingredient> library;

  const _Sections({required this.product, required this.library});

  Widget _unavailable(BuildContext context) => Text(
    context.t('unavailable'),
    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontStyle: FontStyle.italic),
  );

  Widget _chips(BuildContext context, List<String> values, String prefix) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [for (final v in values) Chip(label: Text(labelOf(context, prefix, v)))],
  );

  @override
  Widget build(BuildContext context) {
    final matched = [
      for (final i in library)
        if (product.ingredients.any(i.matches)) i,
    ];
    final description = product.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _gap(
          SectionCard(
            title: context.t('description'),
            child: description == null ? _unavailable(context) : Text(description),
          ),
        ),
        _gap(
          SectionCard(
            title: context.t('benefits'),
            child: product.benefits.isEmpty
                ? _unavailable(context)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final b in product.benefits)
                        Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $b')),
                    ],
                  ),
          ),
        ),
        _gap(
          SectionCard(
            title: context.t('suitable_skin_types'),
            child: product.skinTypes.isEmpty ? _unavailable(context) : _chips(context, product.skinTypes, 'skin_'),
          ),
        ),
        if (product.concerns.isNotEmpty)
          _gap(SectionCard(title: context.t('skin_concerns'), child: _chips(context, product.concerns, 'concern_'))),
        _gap(
          SectionCard(
            title: context.t('ingredients'),
            child: product.ingredients.isEmpty
                ? _unavailable(context)
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final name in product.ingredients)
                        _IngredientChip(name: name, match: library.where((i) => i.matches(name)).firstOrNull),
                    ],
                  ),
          ),
        ),
        if (matched.isNotEmpty)
          _gap(
            SectionCard(
              title: context.t('ingredient_details'),
              child: Column(
                children: [
                  for (final i in matched)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(i.name(context.lang)),
                      subtitle: i.mainFunction(context.lang) == null
                          ? null
                          : Text(i.mainFunction(context.lang)!, maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(Routes.ingredient(i.slug)),
                    ),
                ],
              ),
            ),
          ),
        _gap(
          SectionCard(
            title: context.t('warnings'),
            child: product.warnings.isEmpty
                ? Text(
                    context.t('no_warnings_recorded'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final w in product.warnings)
                        Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $w')),
                    ],
                  ),
          ),
        ),
        if (product.isApi) _gap(_ApiSource(product: product)),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            context.t('disclaimer'),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _gap(Widget child) => Padding(padding: const EdgeInsets.only(bottom: 12), child: child);
}

class _IngredientChip extends StatelessWidget {
  final String name;
  final Ingredient? match;

  const _IngredientChip({required this.name, required this.match});

  @override
  Widget build(BuildContext context) {
    if (match == null) return Chip(label: Text(name));
    return ActionChip(
      avatar: const Icon(Icons.info_outline, size: 16),
      label: Text(name),
      onPressed: () => context.push(Routes.ingredient(match!.slug)),
    );
  }
}

/// For API products: which data comes from Open Beauty Facts and which fields were completed locally.
class _ApiSource extends StatelessWidget {
  final CatalogProduct product;

  const _ApiSource({required this.product});

  @override
  Widget build(BuildContext context) {
    final edited = product.editedFields.map((f) => context.t('field_$f')).join(', ');
    return SectionCard(
      title: context.t('data_source'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('source_obf_note')),
          if (product.hasOverride) ...[
            const SizedBox(height: 8),
            Text(
              context.t('edited_fields', [edited]),
              style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }
}

class _Related extends ConsumerWidget {
  final CatalogProduct product;

  const _Related({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(visibleProductsProvider);
    int score(CatalogProduct p) =>
        (p.category == product.category ? 2 : 0) +
        p.concerns.where(product.concerns.contains).length +
        p.skinTypes.where(product.skinTypes.contains).length;
    final related = [
      for (final p in all)
        if (p.key != product.key && p.category == product.category) p,
    ]..sort((a, b) => score(b).compareTo(score(a)));
    if (related.isEmpty) {
      return Text(context.t('no_related'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant));
    }
    return ProductStrip(products: related.take(8).toList());
  }
}
