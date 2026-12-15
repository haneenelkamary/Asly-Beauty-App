import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/section_header.dart';
import '../../models/routine.dart';
import '../../providers/ingredient_providers.dart';
import '../../providers/product_providers.dart';
import '../../providers/routine_providers.dart';
import '../../services/routine_engine.dart';
import 'routine_notes.dart';

const stepIcons = {
  'cleanser': Icons.water_drop_outlined,
  'treatment': Icons.science_outlined,
  'moisturizer': Icons.spa_outlined,
  'sunscreen': Icons.wb_sunny_outlined,
};

/// My Routine: questionnaire summary, generate a suggestion, the active routine and all saved routines.
class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key});

  void _generate(BuildContext context, WidgetRef ref) {
    final profile = ref.read(skinProfileProvider);
    if (profile == null) {
      context.push(Routes.questionnaire);
      return;
    }
    final result = RoutineEngine.generate(
      profile: profile,
      products: ref.read(visibleProductsProvider),
      library: ref.read(ingredientsProvider),
    );
    final draft = Routine(
      id: 'new',
      name: context.t('suggested_routine'),
      steps: result.steps,
      notes: result.notes,
      generated: true,
    );
    context.push(Routes.routineEdit('new'), extra: draft);
  }

  void _blank(BuildContext context) {
    var n = 0;
    RoutineStep step(String period, String type) =>
        RoutineStep(id: 'step-${DateTime.now().microsecondsSinceEpoch}-${n++}', period: period, stepType: type);
    final draft = Routine(
      id: 'new',
      name: context.t('my_routine'),
      steps: [
        step('am', 'cleanser'),
        step('am', 'moisturizer'),
        step('am', 'sunscreen'),
        step('pm', 'cleanser'),
        step('pm', 'moisturizer'),
      ],
    );
    context.push(Routes.routineEdit('new'), extra: draft);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(skinProfileProvider);
    final routines = ref.watch(routinesProvider);
    final active = ref.watch(activeRoutineProvider);
    final scheme = Theme.of(context).colorScheme;

    return PageScaffold(
      title: context.t('nav_routine'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('skin_profile'), style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (profile == null)
                    Text(context.t('profile_not_set'), style: TextStyle(color: scheme.onSurfaceVariant))
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          avatar: const Icon(Icons.face_outlined, size: 18),
                          label: Text(labelOf(context, 'skin_', profile.skinType)),
                        ),
                        Chip(
                          label: Text(
                            '${context.t('q_sensitivity')}: ${labelOf(context, 'level_', profile.sensitivity)}',
                          ),
                        ),
                        for (final c in profile.concerns) Chip(label: Text(labelOf(context, 'concern_', c))),
                      ],
                    ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                        onPressed: () => context.push(Routes.questionnaire),
                        icon: Icon(profile == null ? Icons.quiz_outlined : Icons.edit_outlined),
                        label: Text(profile == null ? context.t('take_questionnaire') : context.t('edit_answers')),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                        onPressed: () => _generate(context, ref),
                        icon: const Icon(Icons.auto_awesome),
                        label: Text(context.t('generate_routine')),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                        onPressed: () => _blank(context),
                        icon: const Icon(Icons.add),
                        label: Text(context.t('create_blank_routine')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (active != null) ...[
            SectionHeader(title: context.t('active_routine')),
            _RoutineCard(routine: active, expanded: true),
          ],
          SectionHeader(title: context.t('saved_routines')),
          if (routines.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  context.t('no_saved_routines'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          else
            for (final r in routines)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RoutineCard(routine: r),
              ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _RoutineCard extends ConsumerWidget {
  final Routine routine;
  final bool expanded;

  const _RoutineCard({required this.routine, this.expanded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeId = ref.watch(activeRoutineProvider)?.id;
    final products = ref.watch(knownProductsProvider);
    final scheme = Theme.of(context).colorScheme;
    final isActive = activeId == routine.id;
    final deleteTitle = context.t('delete_routine');
    final deleteMessage = context.t('delete_routine_confirm', [routine.name]);
    final deleteLabel = context.t('delete');

    Widget period(String p) {
      final steps = routine.stepsFor(p);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            labelOf(context, 'period_', p),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.primary),
          ),
          const SizedBox(height: 6),
          if (steps.isEmpty) Text(context.t('no_steps'), style: TextStyle(color: scheme.onSurfaceVariant)),
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(stepIcons[s.stepType], size: 18, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${labelOf(context, 'step_', s.stepType)}: ${products.where((p) => p.key == s.productKey).map((p) => p.name).firstOrNull ?? context.t('no_product_selected')}',
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(routine.name, style: Theme.of(context).textTheme.titleMedium)),
                if (isActive && !expanded) Icon(Icons.check_circle, color: scheme.primary),
                PopupMenuButton<String>(
                  onSelected: (value) async {
  if (value == 'edit') {
    context.push(Routes.routineEdit(routine.id));
    return;
  }

  if (value == 'active') {
    await ref.read(activeRoutineIdProvider.notifier).set(routine.id);
    return;
  }

  if (value == 'delete') {
    final ok = await confirmDialog(
      context,
      title: deleteTitle,
      message: deleteMessage,
      confirmLabel: deleteLabel,
      destructive: true,
    );

    if (ok) {
      await ref.read(routinesProvider.notifier).delete(routine.id);
    }
  }
},
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'edit', child: Text(context.t('edit'))),
                    if (!isActive) PopupMenuItem(value: 'active', child: Text(context.t('set_active'))),
                    PopupMenuItem(value: 'delete', child: Text(context.t('delete'))),
                  ],
                ),
              ],
            ),
            Text(
              context.t('updated_on', [formatDate(DateTime.fromMillisecondsSinceEpoch(routine.updatedAt))]),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) => c.maxWidth > 520
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: period('am')),
                        const SizedBox(width: 16),
                        Expanded(child: period('pm')),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [period('am'), const SizedBox(height: 12), period('pm')],
                    ),
            ),
            if (expanded && routine.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              RoutineNotes(notes: routine.notes),
            ],
          ],
        ),
      ),
    );
  }
}
