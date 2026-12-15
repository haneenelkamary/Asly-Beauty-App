import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/constants/vocab.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/product_widgets.dart';
import '../../core/widgets/section_header.dart';
import '../../models/catalog_product.dart';
import '../../models/ingredient.dart';
import '../../models/skin_profile.dart';
import '../../providers/ingredient_providers.dart';
import '../../providers/product_providers.dart';
import '../../providers/routine_providers.dart';

/// Home dashboard built from real data: local products, cached API products, the saved routine and favorites.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Orders products by how well they fit the questionnaire answers (skin type +2, each concern +1).
  static List<CatalogProduct> recommended(List<CatalogProduct> products, SkinProfile? profile) {
    if (profile == null) return products.where((p) => p.isApi && p.thumbnailUrl != null).take(8).toList();
    int score(CatalogProduct p) =>
        (p.skinTypes.contains(profile.skinType) ? 2 : 0) + profile.concerns.where(p.concerns.contains).length;
    final scored = [
      for (final p in products)
        if (score(p) > 0) p,
    ]..sort((a, b) => score(b).compareTo(score(a)));
    return scored.take(8).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(visibleProductsProvider);
    final profile = ref.watch(skinProfileProvider);
    final featured = products.where((p) => p.isLocal).take(8).toList();
    final suggested = recommended(products, profile);
    final ingredients = ref.watch(ingredientsProvider);

    return PageScaffold(
      title: context.t('app_name'),
      actions: const [Padding(padding: EdgeInsetsDirectional.only(end: 12), child: AppLogo(width: 56))],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Greeting(),
          const SizedBox(height: 16),
          const _QuickAccess(),
          const SizedBox(height: 4),
          _DailyHighlight(ingredients: ingredients),
          SectionHeader(title: context.t('home_categories')),
          const _CategoryChips(),
          if (featured.isNotEmpty) ...[
            SectionHeader(
              title: context.t('home_featured'),
              actionLabel: context.t('see_all'),
              onAction: () => context.go(Routes.explore),
            ),
            ProductStrip(products: featured),
          ],
          SectionHeader(title: context.t('home_recommended')),
          if (suggested.isEmpty)
            Text(
              profile == null ? context.t('home_recommended_no_profile') : context.t('home_recommended_empty'),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            )
          else
            ProductStrip(products: suggested),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hour = DateTime.now().hour;
    final key = hour < 12 ? 'greet_morning' : (hour < 18 ? 'greet_afternoon' : 'greet_evening');
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t(key),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 4),
          Text(context.t('home_subtitle'), style: TextStyle(color: scheme.onPrimaryContainer)),
          const SizedBox(height: 14),
          TextField(
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('search_hint')),
            onSubmitted: (value) {
              ref.read(catalogFiltersProvider.notifier)
                ..reset()
                ..setQuery(value.trim());
              context.go(Routes.explore);
            },
          ),
        ],
      ),
    );
  }
}

class _QuickAccess extends ConsumerWidget {
  const _QuickAccess();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routine = ref.watch(activeRoutineProvider);
    final favoriteKeys = ref.watch(favoritesProvider);
    final favorites = ref.watch(visibleProductsProvider).where((p) => favoriteKeys.contains(p.key)).length;
    final cards = [
      _QuickCard(
        icon: Icons.spa_outlined,
        title: context.t('nav_routine'),
        subtitle: routine == null ? context.t('quick_routine_empty') : routine.name,
        onTap: () => context.go(Routes.routine),
      ),
      _QuickCard(
        icon: Icons.favorite_border,
        title: context.t('favorites'),
        subtitle: context.t('quick_favorites_count', [favorites]),
        onTap: () => context.go(Routes.discoverTab('favorites')),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(children: [cards[0], const SizedBox(height: 12), cards[1]]);
        }
        return Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        );
      },
    );
  }
}

class _QuickCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(icon, color: scheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Skincare tip of the day" with an ingredient highlight that changes every day.
class _DailyHighlight extends StatelessWidget {
  final List<Ingredient> ingredients;

  const _DailyHighlight({required this.ingredients});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    final tip = context.t('tip_${dayOfYear % 6 + 1}');
    final highlight = ingredients.isEmpty ? null : ingredients[dayOfYear % ingredients.length];
    final scheme = Theme.of(context).colorScheme;
    final function = highlight?.mainFunction(context.lang);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: scheme.primary),
                const SizedBox(width: 8),
                Text(context.t('daily_tip'), style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(tip),
            if (highlight != null) ...[
              const Divider(height: 24),
              Text(
                context.t('ingredient_of_the_day'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(highlight.name(context.lang), style: Theme.of(context).textTheme.titleMedium),
              if (function != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(function)),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => context.push(Routes.ingredient(highlight.slug)),
                  child: Text(context.t('view_details')),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips();

  static const _icons = {
    'cleanser': Icons.water_drop_outlined,
    'toner': Icons.opacity,
    'serum': Icons.science_outlined,
    'treatment': Icons.healing_outlined,
    'moisturizer': Icons.spa_outlined,
    'sunscreen': Icons.wb_sunny_outlined,
    'mask': Icons.face_retouching_natural,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final category in Vocab.categories.where((c) => c != 'other'))
          ActionChip(
            avatar: Icon(_icons[category], size: 18),
            label: Text(categoryLabel(context, category)),
            onPressed: () {
              ref.read(catalogFiltersProvider.notifier)
                ..reset()
                ..setCategory(category);
              context.go(Routes.explore);
            },
          ),
      ],
    );
  }
}
