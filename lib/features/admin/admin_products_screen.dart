import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/product_widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../models/catalog_filters.dart';
import '../../models/catalog_product.dart';
import '../../providers/product_providers.dart';

/// Admin product list: add, edit, delete (local products), hide / show, reset local edits (API products).
class AdminProductsScreen extends ConsumerStatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  ConsumerState<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends ConsumerState<AdminProductsScreen> {
  final _search = TextEditingController();
  String _query = '';
  SourceFilter _source = SourceFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _setHidden(CatalogProduct p, bool hidden) async {
    if (p.isLocal) {
      final local = ref.read(localProductsProvider).firstWhere((l) => l.key == p.key);
      await ref.read(localProductsProvider.notifier).setHidden(local, hidden);
    } else {
      await ref.read(overridesProvider.notifier).setHidden(p.key, hidden);
    }
  }

  Future<void> _delete(CatalogProduct p) async {
    final ok = await confirmDialog(
      context,
      title: context.t('delete_product'),
      message: context.t('delete_product_confirm', [p.name]),
      confirmLabel: context.t('delete'),
      destructive: true,
    );
    if (!ok) return;
    await ref.read(localProductsProvider.notifier).delete(p.rawId);
    if (ref.read(favoritesProvider).contains(p.key)) await ref.read(favoritesProvider.notifier).toggle(p.key);
    ref.read(compareProvider.notifier).remove(p.key);
    if (mounted) showSnack(context, context.t('product_deleted'));
  }

  Future<void> _resetOverride(CatalogProduct p) async {
    final ok = await confirmDialog(
      context,
      title: context.t('reset_to_original'),
      message: context.t('reset_to_original_confirm'),
      confirmLabel: context.t('reset'),
    );
    if (ok) await ref.read(overridesProvider.notifier).remove(p.key);
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final products = [
      for (final p in ref.watch(knownProductsProvider))
        if ((_source == SourceFilter.all || (_source == SourceFilter.local) == p.isLocal) &&
            (q.isEmpty || '${p.name} ${p.brand}'.toLowerCase().contains(q)))
          p,
    ];
    return PageScaffold(
      title: context.t('admin_products'),
      maxWidth: 900,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.adminProduct('new')),
        icon: const Icon(Icons.add),
        label: Text(context.t('add_product')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: context.t('search_products'),
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<SourceFilter>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: SourceFilter.all, label: Text(context.t('all'))),
                    ButtonSegment(value: SourceFilter.local, label: Text(context.t('source_local'))),
                    ButtonSegment(value: SourceFilter.api, label: Text(context.t('source_api'))),
                  ],
                  selected: {_source},
                  onSelectionChanged: (s) => setState(() => _source = s.first),
                ),
              ],
            ),
          ),
          Expanded(
            child: products.isEmpty
                ? EmptyStateView(
                    icon: Icons.inventory_2_outlined,
                    title: context.t('no_products_found'),
                    message: _source == SourceFilter.api ? context.t('admin_no_api_hint') : null,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    itemCount: products.length,
                    itemBuilder: (context, i) {
                      final p = products[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ProductTile(
                          product: p,
                          onTap: () => context.push(Routes.adminProduct(p.key)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Tooltip(
                                message: p.hidden ? context.t('show') : context.t('hide'),
                                child: Switch(value: !p.hidden, onChanged: (visible) => _setHidden(p, !visible)),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'edit') context.push(Routes.adminProduct(p.key));
                                  if (v == 'view') context.push(Routes.product(p.key));
                                  if (v == 'delete') _delete(p);
                                  if (v == 'reset') _resetOverride(p);
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(value: 'edit', child: Text(context.t('edit'))),
                                  PopupMenuItem(value: 'view', child: Text(context.t('view_details'))),
                                  if (p.isLocal) PopupMenuItem(value: 'delete', child: Text(context.t('delete'))),
                                  if (p.isApi && p.hasOverride)
                                    PopupMenuItem(value: 'reset', child: Text(context.t('reset_to_original'))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
