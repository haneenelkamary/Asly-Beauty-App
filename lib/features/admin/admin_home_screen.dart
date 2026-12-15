
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/section_header.dart';
import '../../providers/ingredient_providers.dart';
import '../../providers/product_providers.dart';
import '../../providers/settings_providers.dart';

/// Admin overview: live counts from the local database and links to every management screen.
class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  Future<void> _changePin(BuildContext context, WidgetRef ref) async {
    final pin = await promptDialog(
      context,
      title: context.t('change_pin'),
      label: context.t('new_pin'),
      keyboardType: TextInputType.number,
      validator: (v) => (v == null || v.trim().length < 4)
          ? context.t('pin_too_short')
          : null,
    );

    if (pin == null) return;

    await ref.read(adminSessionProvider.notifier).changePin(pin);

    if (context.mounted) {
      showSnack(context, context.t('pin_changed'));
    }
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: context.t('clear_cache'),
      message: context.t('clear_cache_confirm'),
      confirmLabel: context.t('clear'),
      destructive: true,
    );

    if (!ok) return;

    await ref.read(apiCacheProvider.notifier).clear();

    if (context.mounted) {
      showSnack(context, context.t('cache_cleared'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locals = ref.watch(localProductsProvider);
    final cache = ref.watch(apiCacheProvider);
    final overrides = ref.watch(overridesProvider);
    final hidden = ref.watch(knownProductsProvider).where((p) => p.hidden).length;
    final ingredients = ref.watch(ingredientsProvider);
    final scheme = Theme.of(context).colorScheme;

    final stats = <(IconData, String, int)>[
      (Icons.inventory_2_outlined, context.t('stat_local'), locals.length),
      (Icons.public, context.t('stat_cached'), cache.length),
      (Icons.edit_note, context.t('stat_overrides'), overrides.length),
      (Icons.visibility_off_outlined, context.t('stat_hidden'), hidden),
      (Icons.science_outlined, context.t('stat_ingredients'), ingredients.length),
    ];

    return PageScaffold(
      title: context.t('admin_dashboard'),
      maxWidth: 900,
      actions: [
        IconButton(
          tooltip: context.t('lock'),
          icon: const Icon(Icons.lock_outline),
          onPressed: () {
            ref.read(adminSessionProvider.notifier).lock();
            context.go(Routes.profile);
          },
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final s in stats)
                SizedBox(
                  width: 160,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(s.$1, color: scheme.primary),
                          const SizedBox(height: 8),
                          Text(
                            '${s.$3}',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text(
                            s.$2,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),

          SectionHeader(title: context.t('manage')),

          _NavTile(
            icon: Icons.inventory_2_outlined,
            title: context.t('admin_products'),
            subtitle: context.t('admin_products_hint'),
            onTap: () => context.push('/admin/products'),
          ),

          _NavTile(
            icon: Icons.category_outlined,
            title: context.t('admin_categories'),
            subtitle: context.t('admin_categories_hint'),
            onTap: () => context.push('/admin/categories'),
          ),

          _NavTile(
            icon: Icons.science_outlined,
            title: context.t('admin_ingredients'),
            subtitle: context.t('admin_ingredients_hint'),
            onTap: () => context.push('/admin/ingredients'),
          ),

          SectionHeader(title: context.t('maintenance')),

          _NavTile(
            icon: Icons.password,
            title: context.t('change_pin'),
            subtitle: context.t('change_pin_hint'),
            onTap: () => _changePin(context, ref),
          ),

          _NavTile(
            icon: Icons.delete_sweep_outlined,
            title: context.t('clear_cache'),
            subtitle: context.t('clear_cache_hint'),
            onTap: () => _clearCache(context, ref),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }
}
