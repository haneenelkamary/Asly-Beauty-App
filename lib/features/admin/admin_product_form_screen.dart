import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/vocab.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/json_utils.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/product_image.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../models/catalog_product.dart';
import '../../models/local_product.dart';
import '../../models/product_override.dart';
import '../../providers/product_providers.dart';

/// Add / edit a local product, or complete an Open Beauty Facts product through a local override.
/// [productId] is `new`, a local product key or an API product key (`~` instead of `:`).
///
/// For API products the original API data is never changed: only the fields that differ from it are stored
/// in a [ProductOverride].
class AdminProductFormScreen extends ConsumerStatefulWidget {
  final String productId;

  const AdminProductFormScreen({super.key, required this.productId});

  @override
  ConsumerState<AdminProductFormScreen> createState() => _AdminProductFormScreenState();
}

class _AdminProductFormScreenState extends ConsumerState<AdminProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final String? _key = widget.productId == 'new' ? null : Routes.keyFromRouteId(widget.productId);
  late final CatalogProduct? _product = _key == null ? null : ref.read(productByKeyProvider(_key));

  bool get _isNew => _key == null;
  bool get _isApi => _product?.isApi ?? false;

  /// What an API product looks like without any override (used to find which fields were really changed).
  late final CatalogProduct? _baseline = (_product?.original == null)
      ? null
      : CatalogProduct.fromApi(_product!.original!);

  late final _name = TextEditingController(text: _product?.name ?? '');
  late final _brand = TextEditingController(text: _product?.brand ?? '');
  late final _price = TextEditingController(text: _product?.price == null ? '' : _product!.price.toString());
  late final _currency = TextEditingController(text: _product?.currency ?? 'EGP');
  late final _size = TextEditingController(text: _product?.size ?? '');
  late final _barcode = TextEditingController(text: _product?.barcode ?? '');
  late final _image = TextEditingController(text: _product?.imageUrl ?? '');
  late final _description = TextEditingController(text: _product?.description ?? '');
  late final _ingredients = TextEditingController(text: _product?.ingredients.join(', ') ?? '');
  late final _benefits = TextEditingController(text: _product?.benefits.join('\n') ?? '');
  late final _warnings = TextEditingController(text: _product?.warnings.join('\n') ?? '');

  String _category = 'other';
  List<String> _skinTypes = [];
  List<String> _concerns = [];
  late bool _hidden = _product?.hidden ?? false;

  @override
  void initState() {
    super.initState();
    _category = _product?.category ?? 'other';
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _brand,
      _price,
      _currency,
      _size,
      _barcode,
      _image,
      _description,
      _ingredients,
      _benefits,
      _warnings,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? context.t('required_field') : null;

  String? _priceValidator(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final value = double.tryParse(v.trim());
    return (value == null || value < 0) ? context.t('invalid_price') : null;
  }

  String? _imageValidator(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return cleanUrl(v.trim()) == null ? context.t('invalid_url') : null;
  }

  String? _barcodeValidator(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return null;
    if (!RegExp(r'^\d{8,14}$').hasMatch(text)) return context.t('invalid_barcode');
    final duplicate = ref.read(localProductsProvider).any((p) => p.barcode == text && p.key != _key);
    return duplicate ? context.t('barcode_duplicate') : null;
  }

  String? _nullIfEmpty(String text) => text.trim().isEmpty ? null : text.trim();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    if (_isApi) {
      await _saveOverride();
    } else {
      await _saveLocal();
    }
    if (!mounted) return;
    showSnack(context, context.t('product_saved'));
    context.pop();
  }

  Future<void> _saveLocal() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final old = _product;
    final id = old?.rawId ?? 'p-$now';
    final seed = old?.isSeed ?? false;
    await ref
        .read(localProductsProvider.notifier)
        .save(
          LocalProduct(
            id: id,
            name: _name.text.trim(),
            brand: _brand.text.trim(),
            category: _category,
            description: _nullIfEmpty(_description.text),
            price: double.tryParse(_price.text.trim()),
            currency: _nullIfEmpty(_currency.text) ?? 'EGP',
            size: _nullIfEmpty(_size.text),
            barcode: _nullIfEmpty(_barcode.text),
            imageUrl: cleanUrl(_image.text.trim()),
            ingredients: parseIngredientText(_ingredients.text),
            benefits: splitLines(_benefits.text),
            skinTypes: _skinTypes,
            concerns: _concerns,
            warnings: splitLines(_warnings.text),
            hidden: _hidden,
            isSeed: seed,
            createdAt: old == null ? now : (ref.read(localProductsProvider).firstWhere((l) => l.id == id).createdAt),
            updatedAt: now,
          ),
        );
  }

  /// Stores only what differs from the API data. Everything else stays null = "use the API value".
  Future<void> _saveOverride() async {
    final base = _baseline!;
    String? text(TextEditingController c, String original) {
      final value = c.text.trim();
      return (value.isEmpty || value == original) ? null : value;
    }

    List<String>? list(List<String> value, List<String> original) {
      final same =
          value.length == original.length && Iterable<int>.generate(value.length).every((i) => value[i] == original[i]);
      return same ? null : value;
    }

    final price = double.tryParse(_price.text.trim());
    final image = cleanUrl(_image.text.trim());
    await ref
        .read(overridesProvider.notifier)
        .save(
          ProductOverride(
            key: _key!,
            name: text(_name, base.name),
            brand: text(_brand, base.brand),
            category: _category == base.category ? null : _category,
            description: text(_description, base.description ?? ''),
            price: price,
            currency: price == null ? null : _nullIfEmpty(_currency.text),
            imageUrl: image == base.imageUrl ? null : image,
            ingredients: list(parseIngredientText(_ingredients.text), base.ingredients),
            benefits: list(splitLines(_benefits.text), base.benefits),
            skinTypes: list(_skinTypes, base.skinTypes),
            concerns: list(_concerns, base.concerns),
            warnings: list(splitLines(_warnings.text), base.warnings),
            hidden: _hidden,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> _resetOverride() async {
    final ok = await confirmDialog(
      context,
      title: context.t('reset_to_original'),
      message: context.t('reset_to_original_confirm'),
      confirmLabel: context.t('reset'),
    );
    if (!ok) return;
    await ref.read(overridesProvider.notifier).remove(_key!);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isNew && _product == null) {
      return PageScaffold(
        title: context.t('edit_product'),
        body: EmptyStateView(icon: Icons.search_off, title: context.t('product_not_found')),
      );
    }
    final categories = ref.watch(allCategoriesProvider);
    return PageScaffold(
      title: _isNew ? context.t('add_product') : context.t('edit_product'),
      maxWidth: AppSizes.maxFormWidth,
      actions: [TextButton(onPressed: _save, child: Text(context.t('save')))],
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_isApi) _OriginalCard(product: _product!),
            if (_isApi) const SizedBox(height: 12),
            AppTextField(controller: _name, label: context.t('product_name'), validator: _required, maxLength: 120),
            const SizedBox(height: 8),
            AppTextField(
              controller: _brand,
              label: context.t('brand'),
              validator: _isApi ? null : _required,
              maxLength: 80,
            ),
            const SizedBox(height: 12),
            SingleChoiceFormField(
              label: context.t('category'),
              options: [for (final c in categories) MapEntry(c, categoryLabel(context, c))],
              initialValue: categories.contains(_category) ? _category : 'other',
              validator: (v) => v == null ? context.t('required_choice') : null,
              onSaved: (v) => _category = v ?? 'other',
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: AppTextField(
                    controller: _price,
                    label: context.t('price'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: _priceValidator,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: AppTextField(controller: _currency, label: context.t('currency'), maxLength: 5),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!_isApi) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(controller: _size, label: context.t('size'), hint: '30 ml'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      controller: _barcode,
                      label: context.t('barcode'),
                      keyboardType: TextInputType.number,
                      validator: _barcodeValidator,
                      helper: context.t('barcode_helper'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            _ImageField(controller: _image, validator: _imageValidator),
            const SizedBox(height: 16),
            AppTextField(controller: _description, label: context.t('description'), minLines: 3, maxLines: 6),
            const SizedBox(height: 16),
            AppTextField(
              controller: _ingredients,
              label: context.t('ingredients'),
              helper: context.t('ingredients_helper'),
              minLines: 2,
              maxLines: 6,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _benefits,
              label: context.t('benefits'),
              helper: context.t('one_per_line'),
              minLines: 2,
              maxLines: 6,
            ),
            const SizedBox(height: 16),
            MultiChoiceFormField(
              label: context.t('suitable_skin_types'),
              options: optionsOf(context, 'skin_', Vocab.skinTypes),
              initialValue: _product?.skinTypes ?? const [],
              onSaved: (v) => _skinTypes = v ?? [],
            ),
            const SizedBox(height: 16),
            MultiChoiceFormField(
              label: context.t('skin_concerns'),
              options: optionsOf(context, 'concern_', Vocab.concerns),
              initialValue: _product?.concerns ?? const [],
              onSaved: (v) => _concerns = v ?? [],
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _warnings,
              label: context.t('warnings'),
              helper: context.t('one_per_line'),
              minLines: 2,
              maxLines: 5,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.t('hide_product')),
              subtitle: Text(context.t('hide_product_hint')),
              value: _hidden,
              onChanged: (v) => setState(() => _hidden = v),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: Text(context.t('save'))),
            if (_isApi && _product!.hasOverride) ...[
              const SizedBox(height: 10),
              OutlinedButton(onPressed: _resetOverride, child: Text(context.t('reset_to_original'))),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Image URL field with a live preview and a button to remove the picture.
class _ImageField extends StatefulWidget {
  final TextEditingController controller;
  final String? Function(String?) validator;

  const _ImageField({required this.controller, required this.validator});

  @override
  State<_ImageField> createState() => _ImageFieldState();
}

class _ImageFieldState extends State<_ImageField> {
  @override
  Widget build(BuildContext context) {
    final url = cleanUrl(widget.controller.text.trim());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          controller: widget.controller,
          label: context.t('image_url'),
          hint: 'https://…',
          keyboardType: TextInputType.url,
          validator: widget.validator,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: 84, height: 84, child: ProductImage(url: url)),
            ),
            const SizedBox(width: 12),
            if (widget.controller.text.isNotEmpty)
              TextButton.icon(
                onPressed: () => setState(widget.controller.clear),
                icon: const Icon(Icons.delete_outline),
                label: Text(context.t('remove_image')),
              ),
          ],
        ),
      ],
    );
  }
}

/// Read-only summary of what Open Beauty Facts returned (it is never modified).
class _OriginalCard extends StatelessWidget {
  final CatalogProduct product;

  const _OriginalCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final api = product.original!;
    final scheme = Theme.of(context).colorScheme;
    String value(String? v) => v ?? context.t('unavailable');
    return SectionCard(
      title: context.t('original_api_data'),
      trailing: const TagBadge(label: 'Open Beauty Facts', icon: Icons.public),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('override_explainer'), style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 10),
          Text('${context.t('barcode')}: ${api.code}'),
          Text('${context.t('product_name')}: ${api.name}'),
          Text('${context.t('brand')}: ${value(api.firstBrand)}'),
          Text('${context.t('ingredients')}: ${value(api.ingredientsText)}'),
        ],
      ),
    );
  }
}
