import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/widgets/state_views.dart';
import '../../providers/ingredient_providers.dart';

/// Discover tab 1: searchable ingredient library.
class IngredientLibraryTab extends ConsumerStatefulWidget {
  const IngredientLibraryTab({super.key});

  @override
  ConsumerState<IngredientLibraryTab> createState() => _IngredientLibraryTabState();
}

class _IngredientLibraryTabState extends ConsumerState<IngredientLibraryTab> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final q = _query.trim().toLowerCase();
    final items = [
      for (final i in ref.watch(ingredientsProvider))
        if (q.isEmpty ||
            '${i.nameEn} ${i.nameAr} ${i.aliases.join(' ')} ${i.mainFunctionEn ?? ''}'.toLowerCase().contains(q))
          i,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _controller,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.t('search_ingredients'),
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? EmptyStateView(icon: Icons.science_outlined, title: context.t('no_ingredients_found'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final ingredient = items[i];
                    final function = ingredient.mainFunction(lang);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(ingredient.name(lang)),
                          subtitle: function == null
                              ? null
                              : Text(function, maxLines: 2, overflow: TextOverflow.ellipsis),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push(Routes.ingredient(ingredient.slug)),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
