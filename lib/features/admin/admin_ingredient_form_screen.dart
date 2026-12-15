import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../models/ingredient.dart';
import '../../providers/ingredient_providers.dart';

/// Add a custom ingredient or edit any library entry. [slug] is `new` for a new entry.
class AdminIngredientFormScreen extends ConsumerStatefulWidget {
  final String slug;

  const AdminIngredientFormScreen({super.key, required this.slug});

  @override
  ConsumerState<AdminIngredientFormScreen> createState() => _AdminIngredientFormScreenState();
}

class _AdminIngredientFormScreenState extends ConsumerState<AdminIngredientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Ingredient? _existing = ref.read(ingredientBySlugProvider(widget.slug));
  late final _nameEn = TextEditingController(text: _existing?.nameEn ?? '');
  late final _nameAr = TextEditingController(text: _existing?.nameAr ?? '');
  late final _aliases = TextEditingController(text: _existing?.aliases.join(', ') ?? '');
  late final _functionEn = TextEditingController(text: _existing?.mainFunctionEn ?? '');
  late final _functionAr = TextEditingController(text: _existing?.mainFunctionAr ?? '');
  late final _precautionsEn = TextEditingController(text: _existing?.precautionsEn ?? '');
  late final _precautionsAr = TextEditingController(text: _existing?.precautionsAr ?? '');
  late final _uses = TextEditingController(text: _existing?.commonUses ?? '');
  late final _benefits = TextEditingController(text: _existing?.benefits ?? '');
  late String _activeClass = _existing?.activeClass ?? 'none';
  late String _irritantClass = _existing?.irritantClass ?? 'none';

  bool get _isNew => _existing == null;

  @override
  void dispose() {
    for (final c in [
      _nameEn,
      _nameAr,
      _aliases,
      _functionEn,
      _functionAr,
      _precautionsEn,
      _precautionsAr,
      _uses,
      _benefits,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _nullIfEmpty(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  String _newSlug() {
    final base = _nameEn.text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final taken = ref.read(ingredientsProvider).map((i) => i.slug).toSet();
    var slug = base.isEmpty ? 'ingredient' : base;
    var n = 2;
    while (taken.contains(slug)) {
      slug = '${base.isEmpty ? 'ingredient' : base}-${n++}';
    }
    return slug;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final old = _existing;
    await ref
        .read(ingredientsProvider.notifier)
        .save(
          Ingredient(
            slug: old?.slug ?? _newSlug(),
            nameEn: _nameEn.text.trim(),
            nameAr: _nameAr.text.trim(),
            aliases: splitItems(_aliases.text),
            mainFunctionEn: _nullIfEmpty(_functionEn),
            mainFunctionAr: _nullIfEmpty(_functionAr),
            precautionsEn: _nullIfEmpty(_precautionsEn),
            precautionsAr: _nullIfEmpty(_precautionsAr),
            commonUses: _nullIfEmpty(_uses),
            benefits: _nullIfEmpty(_benefits),
            activeClass: _activeClass == 'none' ? null : _activeClass,
            irritantClass: _irritantClass == 'none' ? null : _irritantClass,
            sortOrder: old?.sortOrder ?? 999,
            isCustom: old?.isCustom ?? true,
            edited: old != null && !old.isCustom,
          ),
        );
    if (!mounted) return;
    showSnack(context, context.t('ingredient_saved'));
    context.pop();
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: context.t('delete_ingredient'),
      message: context.t('delete_ingredient_confirm', [_existing!.nameEn]),
      confirmLabel: context.t('delete'),
      destructive: true,
    );
    if (!ok) return;
    await ref.read(ingredientsProvider.notifier).delete(_existing.slug);
    if (mounted) context.pop();
  }

  Widget _classPicker(String label, List<String> values, String selected, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in values)
              ChoiceChip(label: Text(context.t('class_$v')), selected: selected == v, onSelected: (_) => onChanged(v)),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slug != 'new' && _existing == null) {
      return PageScaffold(
        title: context.t('edit_ingredient'),
        body: Center(child: Text(context.t('ingredient_not_found'))),
      );
    }
    return PageScaffold(
      title: _isNew ? context.t('add_ingredient') : context.t('edit_ingredient'),
      maxWidth: AppSizes.maxFormWidth,
      actions: [
        if (_existing?.isCustom ?? false)
          IconButton(tooltip: context.t('delete'), icon: const Icon(Icons.delete_outline), onPressed: _delete),
        TextButton(onPressed: _save, child: Text(context.t('save'))),
      ],
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppTextField(
              controller: _nameEn,
              label: context.t('name_en'),
              validator: (v) => (v == null || v.trim().isEmpty) ? context.t('required_field') : null,
            ),
            const SizedBox(height: 12),
            AppTextField(controller: _nameAr, label: context.t('name_ar')),
            const SizedBox(height: 12),
            AppTextField(
              controller: _aliases,
              label: context.t('aliases'),
              helper: context.t('aliases_helper'),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            AppTextField(controller: _functionEn, label: context.t('function_en'), minLines: 2, maxLines: 5),
            const SizedBox(height: 12),
            AppTextField(controller: _functionAr, label: context.t('function_ar'), minLines: 2, maxLines: 5),
            const SizedBox(height: 12),
            AppTextField(controller: _precautionsEn, label: context.t('precautions_en'), minLines: 2, maxLines: 5),
            const SizedBox(height: 12),
            AppTextField(controller: _precautionsAr, label: context.t('precautions_ar'), minLines: 2, maxLines: 5),
            const SizedBox(height: 12),
            AppTextField(controller: _uses, label: context.t('common_uses'), minLines: 2, maxLines: 5),
            const SizedBox(height: 12),
            AppTextField(controller: _benefits, label: context.t('potential_benefits'), minLines: 2, maxLines: 5),
            const SizedBox(height: 16),
            _classPicker(
              context.t('active_class'),
              const ['none', 'retinoid', 'aha', 'bha', 'benzoyl_peroxide'],
              _activeClass,
              (v) => setState(() => _activeClass = v),
            ),
            const SizedBox(height: 16),
            _classPicker(
              context.t('irritant_class'),
              const ['none', 'fragrance', 'denatured_alcohol'],
              _irritantClass,
              (v) => setState(() => _irritantClass = v),
            ),
            const SizedBox(height: 8),
            Text(context.t('class_hint'), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 20),
            FilledButton(onPressed: _save, child: Text(context.t('save'))),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
