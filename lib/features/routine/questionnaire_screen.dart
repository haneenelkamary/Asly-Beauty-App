import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/vocab.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../models/skin_profile.dart';
import '../../providers/routine_providers.dart';

/// The skin questionnaire: a validated form whose answers are saved in the local database and can be edited later.
class QuestionnaireScreen extends ConsumerStatefulWidget {
  const QuestionnaireScreen({super.key});

  @override
  ConsumerState<QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends ConsumerState<QuestionnaireScreen> {
  final _formKey = GlobalKey<FormState>();
  late final SkinProfile? _existing = ref.read(skinProfileProvider);
  late final TextEditingController _avoid = TextEditingController(text: _existing?.avoidTerms.join(', ') ?? '');

  String? _skinType;
  String? _sensitivity;
  List<String> _concerns = [];
  List<String> _habits = [];
  late bool _fragranceFree = _existing?.fragranceFree ?? false;
  late String _routineSize = _existing?.routineSize ?? 'basic';

  @override
  void dispose() {
    _avoid.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    await ref
        .read(skinProfileProvider.notifier)
        .save(
          SkinProfile(
            skinType: _skinType!,
            sensitivity: _sensitivity!,
            concerns: _concerns,
            habits: _habits,
            avoidTerms: splitItems(_avoid.text),
            fragranceFree: _fragranceFree,
            routineSize: _routineSize,
          ),
        );
    if (!mounted) return;
    showSnack(context, context.t('questionnaire_saved'));
    context.canPop() ? context.pop() : context.go(Routes.routine);
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: context.t('questionnaire'),
      maxWidth: AppSizes.maxFormWidth,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(context.t('questionnaire_intro')),
            const SizedBox(height: 20),
            SingleChoiceFormField(
              label: context.t('q_skin_type'),
              options: optionsOf(context, 'skin_', Vocab.skinTypes),
              initialValue: _existing?.skinType,
              validator: (v) => v == null ? context.t('required_choice') : null,
              onSaved: (v) => _skinType = v,
            ),
            const SizedBox(height: 22),
            SingleChoiceFormField(
              label: context.t('q_sensitivity'),
              options: optionsOf(context, 'level_', Vocab.sensitivityLevels),
              initialValue: _existing?.sensitivity,
              validator: (v) => v == null ? context.t('required_choice') : null,
              onSaved: (v) => _sensitivity = v,
            ),
            const SizedBox(height: 22),
            MultiChoiceFormField(
              label: context.t('q_concerns'),
              options: optionsOf(context, 'concern_', Vocab.concerns),
              initialValue: _existing?.concerns ?? const [],
              maxSelection: 3,
              validator: (v) => (v == null || v.isEmpty) ? context.t('required_concern') : null,
              onSaved: (v) => _concerns = v ?? [],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(context.t('q_concerns_hint'), style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(height: 22),
            MultiChoiceFormField(
              label: context.t('q_habits'),
              options: optionsOf(context, 'habit_', Vocab.habits),
              initialValue: _existing?.habits ?? const [],
              onSaved: (v) => _habits = v ?? [],
            ),
            const SizedBox(height: 22),
            AppTextField(
              controller: _avoid,
              label: context.t('q_avoid'),
              hint: context.t('q_avoid_hint'),
              helper: context.t('q_avoid_helper'),
              maxLines: 2,
              validator: (value) {
                final bad = splitItems(value ?? '').where((t) => t.length < 3);
                return bad.isEmpty ? null : context.t('avoid_too_short');
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.t('q_fragrance_free')),
              value: _fragranceFree,
              onChanged: (v) => setState(() => _fragranceFree = v),
            ),
            const SizedBox(height: 12),
            Text(context.t('q_routine_size'), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                for (final s in Vocab.routineSizes) ButtonSegment(value: s, label: Text(labelOf(context, 'size_', s))),
              ],
              selected: {_routineSize},
              onSelectionChanged: (s) => setState(() => _routineSize = s.first),
            ),
            const SizedBox(height: 28),
            FilledButton(onPressed: _save, child: Text(context.t('save_answers'))),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
