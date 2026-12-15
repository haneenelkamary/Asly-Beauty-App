import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/widgets/product_widgets.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/state_views.dart';
import '../../providers/product_providers.dart';

/// Discover tab 2: products saved as favorites (persisted in the local database).
class FavoritesTab extends ConsumerWidget {
  const FavoritesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(favoritesProvider);
    final products = [
      for (final p in ref.watch(visibleProductsProvider))
        if (keys.contains(p.key)) p,
    ];
    if (products.isEmpty) {
      return EmptyStateView(
        icon: Icons.favorite_border,
        title: context.t('favorites_empty'),
        message: context.t('favorites_empty_hint'),
        actionLabel: context.t('nav_explore'),
        onAction: () => context.go(Routes.explore),
      );
    }
    final width = MediaQuery.sizeOf(context).width;
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: productGridDelegate(width),
      itemCount: products.length,
      itemBuilder: (context, i) => ProductCard(product: products[i]),
    );
  }
}
