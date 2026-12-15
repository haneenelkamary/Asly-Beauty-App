import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../models/catalog_product.dart';
import '../../providers/product_providers.dart';
import '../utils/formatters.dart';
import '../utils/labels.dart';
import 'badges.dart';
import 'product_image.dart';

/// Heart button that adds / removes a product from the favorites (saved in the local database).
class FavoriteButton extends ConsumerWidget {
  final String productKey;
  final bool filled;

  const FavoriteButton({super.key, required this.productKey, this.filled = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(favoritesProvider.select((f) => f.contains(productKey)));
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: isFavorite ? context.t('remove_favorite') : context.t('add_favorite'),
      style: filled
          ? IconButton.styleFrom(backgroundColor: scheme.surfaceContainerLowest.withValues(alpha: 0.9))
          : null,
      icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border, color: scheme.primary),
      onPressed: () => ref.read(favoritesProvider.notifier).toggle(productKey),
    );
  }
}

/// The product card used in every grid. [heroTag] (optional) animates the picture into the detail screen.
class ProductCard extends StatelessWidget {
  final CatalogProduct product;
  final String? heroTag;

  const ProductCard({super.key, required this.product, this.heroTag});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget image = ProductImage(url: product.thumbnailUrl);
    if (heroTag != null) image = Hero(tag: heroTag!, child: image);

    return Card(
      child: InkWell(
        onTap: () => context.push(Routes.product(product.key), extra: heroTag),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    end: 52,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SourceBadge(product: product),
                    ),
                  ),
                  PositionedDirectional(top: 0, end: 0, child: FavoriteButton(productKey: product.key)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.brand.isEmpty ? categoryLabel(context, product.category) : product.brand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    product.price == null
                        ? context.t('price_unavailable')
                        : formatPrice(product.price!, product.currency),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: product.price == null ? scheme.onSurfaceVariant : scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact row for lists, pickers and the admin screens.
class ProductTile extends StatelessWidget {
  final CatalogProduct product;
  final VoidCallback? onTap;
  final Widget? trailing;

  const ProductTile({super.key, required this.product, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(width: 52, height: 52, child: ProductImage(url: product.thumbnailUrl)),
      ),
      title: Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (product.brand.isNotEmpty) Text(product.brand),
          SourceBadge(product: product),
        ],
      ),
      trailing: trailing,
    );
  }
}

/// A horizontal strip of cards (Home, related products).
class ProductStrip extends StatelessWidget {
  final List<CatalogProduct> products;

  const ProductStrip({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 290,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => SizedBox(width: 180, child: ProductCard(product: products[i])),
      ),
    );
  }
}
