import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../providers/ingredient_providers.dart';

/// Admin list of the ingredient library (edit text, add custom entries).
class AdminIngredientsScreen extends ConsumerStatefulWidget {
  const AdminIngredientsScreen({super.key});

  @override
  ConsumerState<AdminIngredientsScreen> createState() => _AdminIngredientsScreenState();
}

class _AdminIngredientsScreenState extends ConsumerState<AdminIngredientsScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final items = [
      for (final i in ref.watch(ingredientsProvider))
        if (q.isEmpty || '${i.nameEn} ${i.nameAr} ${i.aliases.join(' ')}'.toLowerCase().contains(q)) i,
    ];
    return PageScaffold(
      title: context.t('admin_ingredients'),
      maxWidth: 800,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.adminIngredient('new')),
        icon: const Icon(Icons.add),
        label: Text(context.t('add_ingredient')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.t('search_ingredients'),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final ingredient = items[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(ingredient.name(context.lang)),
                    subtitle: Wrap(
                      spacing: 6,
                      children: [
                        if (ingredient.isCustom) TagBadge(label: context.t('badge_local'), emphasised: true),
                        if (ingredient.edited) TagBadge(label: context.t('badge_edited')),
                      ],
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => context.push(Routes.adminIngredient(ingredient.slug)),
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
