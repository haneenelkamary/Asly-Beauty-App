import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../core/constants/vocab.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/product_picker.dart';
import '../../core/widgets/product_widgets.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../models/catalog_product.dart';
import '../../models/routine.dart';
import '../../providers/ingredient_providers.dart';
import '../../providers/product_providers.dart';
import '../../providers/routine_providers.dart';
import '../../services/routine_engine.dart';
import 'routine_notes.dart';
import 'routine_screen.dart' show stepIcons;

/// Edits a routine: rename, add / remove / reorder steps, change the product of a step, add notes. Warnings from
/// the routine rules update live. [draft] is a routine that is not saved yet (generated or blank).
class RoutineEditScreen extends ConsumerStatefulWidget {
  final String routineId;
  final Routine? draft;

  const RoutineEditScreen({super.key, required this.routineId, this.draft});

  @override
  ConsumerState<RoutineEditScreen> createState() => _RoutineEditScreenState();
}

class _RoutineEditScreenState extends ConsumerState<RoutineEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Routine? _base =
      widget.draft ?? ref.read(routinesProvider).where((r) => r.id == widget.routineId).firstOrNull;
  late final TextEditingController _name = TextEditingController(text: _base?.name ?? '');
  late List<RoutineStep> _steps = [...?_base?.steps];

  bool get _isNew => widget.routineId == 'new';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  List<RoutineStep> _period(String p) => [
    for (final s in _steps)
      if (s.period == p) s,
  ];

  /// Replaces the steps of one period with [list], keeping the other period as it is.
  void _setPeriod(String period, List<RoutineStep> list) {
    setState(() => _steps = period == 'am' ? [...list, ..._period('pm')] : [..._period('am'), ...list]);
  }

  void _update(RoutineStep step) => setState(() => _steps = [for (final s in _steps) s.id == step.id ? step : s]);

  void _addStep(String period, String type) {
    final step = RoutineStep(id: 'step-${DateTime.now().microsecondsSinceEpoch}', period: period, stepType: type);
    _setPeriod(period, [..._period(period), step]);
  }

  Future<void> _pickProduct(RoutineStep step) async {
    final chosen = await showProductPicker(context);
    if (chosen != null) _update(step.copyWith(productKey: chosen.key));
  }

  Future<void> _editNote(RoutineStep step) async {
    final text = await promptDialog(context, title: context.t('step_note'), initial: step.note);
    if (text == null) return;
    _update(text.isEmpty ? step.copyWith(clearNote: true) : step.copyWith(note: text));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final notes = [
      ...RoutineEngine.check(
        steps: _steps,
        products: ref.read(knownProductsProvider),
        library: ref.read(ingredientsProvider),
      ),
      const RoutineNote('disclaimer'),
    ];
    final now = DateTime.now().millisecondsSinceEpoch;
    final base = _base;
    final routine = Routine(
      id: _isNew ? 'routine-$now' : widget.routineId,
      name: _name.text.trim(),
      steps: _steps,
      notes: notes,
      generated: base?.generated ?? false,
      createdAt: (base == null || base.createdAt == 0) ? now : base.createdAt,
    );
    await ref.read(routinesProvider.notifier).save(routine);
    if (ref.read(activeRoutineIdProvider) == null) await ref.read(activeRoutineIdProvider.notifier).set(routine.id);
    if (!mounted) return;
    showSnack(context, context.t('routine_saved'));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_base == null) {
      return PageScaffold(
        title: context.t('edit_routine'),
        body: EmptyStateView(icon: Icons.spa_outlined, title: context.t('routine_not_found')),
      );
    }
    final products = ref.watch(knownProductsProvider);
    final live = RoutineEngine.check(steps: _steps, products: products, library: ref.watch(ingredientsProvider));
    final empty = _steps.where((s) => s.productKey == null).length;

    return PageScaffold(
      title: _isNew ? context.t('new_routine') : context.t('edit_routine'),
      maxWidth: 800,
      actions: [TextButton(onPressed: _save, child: Text(context.t('save')))],
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppTextField(
              controller: _name,
              label: context.t('routine_name'),
              maxLength: 40,
              validator: (v) => (v == null || v.trim().isEmpty) ? context.t('required_field') : null,
            ),
            const SizedBox(height: 8),
            RoutineNotes(
              notes: [
                ...live,
                if (empty > 0) RoutineNote('empty_steps', args: ['$empty']),
              ],
            ),
            for (final period in Vocab.periods) ...[
              SectionHeader(title: labelOf(context, 'period_', period)),
              if (_period(period).isEmpty) Text(context.t('no_steps')),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: _period(period).length,
                onReorderItem: (oldIndex, newIndex) {
                  final list = _period(period);
                  list.insert(newIndex, list.removeAt(oldIndex));
                  _setPeriod(period, list);
                  },
                itemBuilder: (context, i) {
                  final step = _period(period)[i];
                  return _StepCard(
                    key: ValueKey(step.id),
                    index: i,
                    step: step,
                    product: products.where((p) => p.key == step.productKey).firstOrNull,
                    onPickProduct: () => _pickProduct(step),
                    onClearProduct: () => _update(step.copyWith(clearProduct: true)),
                    onType: (type) => _update(step.copyWith(stepType: type)),
                    onNote: () => _editNote(step),
                    onRemove: () => _setPeriod(period, [
                      for (final s in _period(period))
                        if (s.id != step.id) s,
                    ]),
                  );
                },
              ),
              const SizedBox(height: 8),
              PopupMenuButton<String>(
                onSelected: (type) => _addStep(period, type),
                itemBuilder: (context) => [
                  for (final t in Vocab.stepTypes) PopupMenuItem(value: t, child: Text(labelOf(context, 'step_', t))),
                ],
                child: AbsorbPointer(
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.add),
                    label: Text(context.t('add_step')),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: Text(context.t('save_routine'))),
            const SizedBox(height: 8),
            Text(
              context.t('disclaimer'),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final int index;
  final RoutineStep step;
  final CatalogProduct? product;
  final VoidCallback onPickProduct;
  final VoidCallback onClearProduct;
  final ValueChanged<String> onType;
  final VoidCallback onNote;
  final VoidCallback onRemove;

  const _StepCard({
    super.key,
    required this.index,
    required this.step,
    required this.product,
    required this.onPickProduct,
    required this.onClearProduct,
    required this.onType,
    required this.onNote,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle, color: scheme.onSurfaceVariant),
                    ),
                  ),
                  Icon(stepIcons[step.stepType], size: 20, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${index + 1}. ${labelOf(context, 'step_', step.stepType)}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: context.t('change_step_type'),
                    onSelected: (v) {
                      if (v == 'note') {
                        onNote();
                      } else if (v == 'remove') {
                        onRemove();
                      } else {
                        onType(v);
                      }
                    },
                    itemBuilder: (context) => [
                      for (final t in Vocab.stepTypes)
                        PopupMenuItem(
                          value: t,
                          child: Text('${context.t('change_to')} ${labelOf(context, 'step_', t)}'),
                        ),
                      const PopupMenuDivider(),
                      PopupMenuItem(value: 'note', child: Text(context.t('step_note'))),
                      PopupMenuItem(value: 'remove', child: Text(context.t('remove_step'))),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: product == null
                    ? OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        onPressed: onPickProduct,
                        icon: const Icon(Icons.add),
                        label: Text(context.t('add_product')),
                      )
                    : ProductTile(
                        product: product!,
                        onTap: onPickProduct,
                        trailing: IconButton(
                          tooltip: context.t('remove_product'),
                          icon: const Icon(Icons.close),
                          onPressed: onClearProduct,
                        ),
                      ),
              ),
              if (step.note != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 8, 0),
                  child: Text(step.note!, style: TextStyle(color: scheme.onSurfaceVariant)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
