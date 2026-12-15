import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/product_image.dart';
import '../../core/widgets/product_picker.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/state_views.dart';
import '../../models/catalog_product.dart';
import '../../providers/product_providers.dart';

/// Discover tab 3: compare up to three products. Wide screens get a table, narrow screens a stacked layout.
class CompareTab extends ConsumerWidget {
  const CompareTab({super.key});

  static const _rows = [
    'brand',
    'category',
    'price',
    'size',
    'skin_types',
    'concerns',
    'benefits',
    'ingredients',
    'warnings',
  ];

  String _value(BuildContext context, CatalogProduct p, String row) {
    final missing = context.t('unavailable');
    String list(List<String> v, [String Function(String)? map]) =>
        v.isEmpty ? missing : v.map(map ?? (s) => s).join(', ');
    switch (row) {
      case 'brand':
        return p.brand.isEmpty ? missing : p.brand;
      case 'category':
        return categoryLabel(context, p.category);
      case 'price':
        return p.price == null ? missing : formatPrice(p.price!, p.currency);
      case 'size':
        return p.size ?? missing;
      case 'skin_types':
        return list(p.skinTypes, (s) => labelOf(context, 'skin_', s));
      case 'concerns':
        return list(p.concerns, (s) => labelOf(context, 'concern_', s));
      case 'benefits':
        return p.benefits.isEmpty ? missing : p.benefits.map((b) => '• $b').join('\n');
      case 'ingredients':
        return list(p.ingredients);
      case 'warnings':
        return p.warnings.isEmpty ? missing : p.warnings.join('\n');
    }
    return missing;
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final chosen = await showProductPicker(context, exclude: ref.read(compareProvider).toSet());
    if (chosen != null) ref.read(compareProvider.notifier).toggle(chosen.key);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(compareProvider);
    final all = ref.watch(knownProductsProvider);
    final products = [for (final k in keys) ...all.where((p) => p.key == k)];

    if (products.isEmpty) {
      return EmptyStateView(
        icon: Icons.compare_arrows,
        title: context.t('compare_empty'),
        message: context.t('compare_empty_hint'),
        actionLabel: context.t('add_product'),
        onAction: () => _add(context, ref),
      );
    }

    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.medium;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final p in products)
              InputChip(
                label: Text(p.name, overflow: TextOverflow.ellipsis),
                onPressed: () => context.push(Routes.product(p.key)),
                onDeleted: () => ref.read(compareProvider.notifier).toggle(p.key),
              ),
            if (products.length < 3)
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: Text(context.t('add_product')),
                onPressed: () => _add(context, ref),
              ),
            TextButton(onPressed: ref.read(compareProvider.notifier).clear, child: Text(context.t('clear_all'))),
          ],
        ),
        const SizedBox(height: 8),
        if (products.length < 2) Text(context.t('compare_need_two'), style: TextStyle(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        if (wide) _table(context, products) else _stacked(context, products),
      ],
    );
  }

  Widget _header(BuildContext context, CatalogProduct p) {
    return Column(
      children: [
        SizedBox(
          height: 96,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ProductImage(url: p.thumbnailUrl, fit: BoxFit.contain),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          p.name,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        SourceBadge(product: p),
      ],
    );
  }

  Widget _table(BuildContext context, List<CatalogProduct> products) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Table(
          columnWidths: const {0: FixedColumnWidth(120)},
          defaultVerticalAlignment: TableCellVerticalAlignment.top,
          border: TableBorder(horizontalInside: BorderSide(color: scheme.outlineVariant)),
          children: [
            TableRow(
              children: [
                const SizedBox.shrink(),
                for (final p in products) Padding(padding: const EdgeInsets.all(8), child: _header(context, p)),
              ],
            ),
            for (final row in _rows)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      context.t('cmp_$row'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
                    ),
                  ),
                  for (final p in products)
                    Padding(padding: const EdgeInsets.all(10), child: _cell(context, _value(context, p, row))),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, String text) {
    final missing = text == context.t('unavailable');
    return Text(
      text,
      style: missing
          ? TextStyle(fontStyle: FontStyle.italic, color: Theme.of(context).colorScheme.onSurfaceVariant)
          : null,
    );
  }

  Widget _stacked(BuildContext context, List<CatalogProduct> products) {
    return Column(
      children: [
        SizedBox(
          height: 190,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => SizedBox(
              width: 150,
              child: Card(
                child: Padding(padding: const EdgeInsets.all(8), child: _header(context, products[i])),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final row in _rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('cmp_$row'), style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (final p in products)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700),
                            ),
                            _cell(context, _value(context, p, row)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
