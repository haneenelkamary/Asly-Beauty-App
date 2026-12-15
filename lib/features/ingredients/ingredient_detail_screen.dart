import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/product_widgets.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../providers/ingredient_providers.dart';
import '../../providers/product_providers.dart';
import '../../providers/settings_providers.dart';

class IngredientDetailScreen extends ConsumerWidget {
  final String slug;

  const IngredientDetailScreen({super.key, required this.slug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ingredient = ref.watch(ingredientBySlugProvider(slug));
    if (ingredient == null) {
      return PageScaffold(
        title: context.t('ingredient_details'),
        body: EmptyStateView(icon: Icons.science_outlined, title: context.t('ingredient_not_found')),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final lang = context.lang;
    final isAdmin = ref.watch(adminSessionProvider);
    final products = [
      for (final p in ref.watch(visibleProductsProvider))
        if (p.ingredients.any(ingredient.matches)) p,
    ];

    Widget info(String? text, String emptyKey) => text == null
        ? Text(
            context.t(emptyKey),
            style: TextStyle(color: scheme.onSurfaceVariant, fontStyle: FontStyle.italic),
          )
        : Text(text);

    return PageScaffold(
      title: context.t('ingredient_details'),
      maxWidth: 800,
      actions: [
        if (isAdmin)
          IconButton(
            tooltip: context.t('admin_edit'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(Routes.adminIngredient(slug)),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(ingredient.name(lang), style: Theme.of(context).textTheme.headlineSmall),
          if (lang == 'ar' && ingredient.nameAr.isNotEmpty)
            Text(ingredient.nameEn, style: TextStyle(color: scheme.onSurfaceVariant)),
          if (ingredient.aliases.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final a in ingredient.aliases) Chip(label: Text(a))]),
          ],
          const SizedBox(height: 16),
          SectionCard(title: context.t('main_function'), child: info(ingredient.mainFunction(lang), 'unavailable')),
          const SizedBox(height: 12),
          SectionCard(title: context.t('common_uses'), child: info(ingredient.commonUses, 'unavailable')),
          const SizedBox(height: 12),
          SectionCard(title: context.t('potential_benefits'), child: info(ingredient.benefits, 'unavailable')),
          const SizedBox(height: 12),
          SectionCard(
            title: context.t('precautions'),
            child: info(ingredient.precautions(lang), 'no_precautions_recorded'),
          ),
          SectionHeader(title: context.t('products_with_ingredient')),
          if (products.isEmpty)
            Text(context.t('no_products_with_ingredient'), style: TextStyle(color: scheme.onSurfaceVariant))
          else
            ProductStrip(products: products.take(10).toList()),
          const SizedBox(height: 16),
          Text(
            context.t('disclaimer'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
