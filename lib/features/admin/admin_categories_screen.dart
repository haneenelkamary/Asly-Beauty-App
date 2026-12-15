import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization/app_localizations.dart';
import '../../core/constants/vocab.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/section_header.dart';
import '../../providers/product_providers.dart';

/// Built-in categories (fixed) and custom categories (add / delete).
class AdminCategoriesScreen extends ConsumerStatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  ConsumerState<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends ConsumerState<AdminCategoriesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  int _usage(String category) {
    final locals = ref.read(localProductsProvider).where((p) => p.category == category).length;
    final overrides = ref.read(overridesProvider).values.where((o) => o.category == category).length;
    return locals + overrides;
  }

  Future<void> _add() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(customCategoriesProvider.notifier).add(_name.text.trim());
    _name.clear();
    if (mounted) showSnack(context, context.t('category_added'));
  }

  Future<void> _delete(String name) async {
    if (_usage(name) > 0) {
      showSnack(context, context.t('category_in_use'));
      return;
    }
    final ok = await confirmDialog(
      context,
      title: context.t('delete_category'),
      message: context.t('delete_category_confirm', [name]),
      confirmLabel: context.t('delete'),
      destructive: true,
    );
    if (ok) await ref.read(customCategoriesProvider.notifier).remove(name);
  }

  @override
  Widget build(BuildContext context) {
    final custom = ref.watch(customCategoriesProvider);
    final taken = {
      ...Vocab.categories,
      for (final c in Vocab.categories) categoryLabel(context, c).toLowerCase(),
      ...custom.map((c) => c.toLowerCase()),
    };
    return PageScaffold(
      title: context.t('admin_categories'),
      maxWidth: 700,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _formKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _name,
                    label: context.t('new_category'),
                    maxLength: 30,
                    onSubmitted: (_) => _add(),
                    validator: (v) {
                      final text = v?.trim() ?? '';
                      if (text.length < 2) return context.t('category_too_short');
                      return taken.contains(text.toLowerCase()) ? context.t('category_exists') : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(90, 48)),
                    onPressed: _add,
                    child: Text(context.t('add')),
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(title: context.t('custom_categories')),
          if (custom.isEmpty) Text(context.t('no_custom_categories')),
          for (final c in custom)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(c),
                subtitle: Text(context.t('used_by', [_usage(c)])),
                trailing: IconButton(
                  tooltip: context.t('delete'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(c),
                ),
              ),
            ),
          SectionHeader(title: context.t('built_in_categories')),
          for (final c in Vocab.categories)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(categoryLabel(context, c)),
                subtitle: Text(context.t('used_by', [_usage(c)])),
              ),
            ),
        ],
      ),
    );
  }
}
