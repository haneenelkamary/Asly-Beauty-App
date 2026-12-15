import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization/app_localizations.dart';
import '../../models/catalog_product.dart';
import '../../providers/product_providers.dart';
import 'product_widgets.dart';
import 'state_views.dart';

/// Bottom sheet with a searchable list of products. Returns the chosen product (or null).
/// [stepFilter] limits the list to products of one routine step type.
Future<CatalogProduct?> showProductPicker(BuildContext context, {Set<String> exclude = const {}, String? stepFilter}) {
  return showModalBottomSheet<CatalogProduct>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.85,
      child: _ProductPicker(exclude: exclude, stepFilter: stepFilter),
    ),
  );
}

class _ProductPicker extends ConsumerStatefulWidget {
  final Set<String> exclude;
  final String? stepFilter;

  const _ProductPicker({required this.exclude, this.stepFilter});

  @override
  ConsumerState<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends ConsumerState<_ProductPicker> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final products = [
      for (final p in ref.watch(visibleProductsProvider))
        if (!widget.exclude.contains(p.key) &&
            (widget.stepFilter == null || p.routineStep == widget.stepFilter) &&
            (q.isEmpty || '${p.name} ${p.brand}'.toLowerCase().contains(q)))
          p,
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _controller,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('search_products')),
            ),
          ),
          Expanded(
            child: products.isEmpty
                ? EmptyStateView(icon: Icons.search_off, title: context.t('no_products_found'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: products.length,
                    itemBuilder: (context, i) =>
                        ProductTile(product: products[i], onTap: () => Navigator.pop(context, products[i])),
                  ),
          ),
        ],
      ),
    );
  }
}
