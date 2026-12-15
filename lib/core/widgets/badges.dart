import 'package:flutter/material.dart';

import '../../app/localization/app_localizations.dart';
import '../../models/catalog_product.dart';

/// Small label such as "Open Beauty Facts", "Local" or "Edited locally".
class TagBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool emphasised;

  const TagBadge({super.key, required this.label, this.icon, this.emphasised = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = emphasised ? scheme.primaryContainer : scheme.surfaceContainerHighest;
    final foreground = emphasised ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: foreground), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows where a product comes from, so API products and local products are always distinguishable.
class SourceBadge extends StatelessWidget {
  final CatalogProduct product;

  const SourceBadge({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    if (product.isApi) {
      return TagBadge(
        label: product.hasOverride ? context.t('badge_api_edited') : context.t('badge_api'),
        icon: Icons.public,
      );
    }
    return TagBadge(
      label: product.isSeed ? context.t('badge_sample') : context.t('badge_local'),
      icon: Icons.inventory_2_outlined,
      emphasised: true,
    );
  }
}
