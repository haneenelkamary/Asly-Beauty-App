
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../models/journal_entry.dart';
import '../../providers/journal_providers.dart';

/// Create or edit one journal entry. [entryId] is `new` for a new entry.
class JournalEditScreen extends ConsumerStatefulWidget {
  final String entryId;

  const JournalEditScreen({super.key, required this.entryId});

  @override
  ConsumerState<JournalEditScreen> createState() => _JournalEditScreenState();
}

class _JournalEditScreenState extends ConsumerState<JournalEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final JournalEntry? _existing = ref
      .read(journalProvider)
      .where((e) => e.id == widget.entryId)
      .firstOrNull;

  late final TextEditingController _title =
      TextEditingController(text: _existing?.title ?? '');

  late final TextEditingController _notes =
      TextEditingController(text: _existing?.notes ?? '');

  late DateTime _date = _existing?.day ?? DateTime.now();

  late double _rating = (_existing?.rating ?? 3).toDouble();

  List<String> _observations = [];

  bool get _isNew => _existing == null;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today) ? today : _date,
      firstDate: DateTime(2020),
      lastDate: today,
    );

    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    _formKey.currentState!.save();

    final now = DateTime.now().millisecondsSinceEpoch;

    await ref.read(journalProvider.notifier).save(
          JournalEntry(
            id: _existing?.id ?? 'entry-$now',
            date: DateTime(
              _date.year,
              _date.month,
              _date.day,
            ).millisecondsSinceEpoch,
            title: _title.text.trim(),
            notes: _notes.text.trim(),
            observations: _observations,
            rating: _rating.round(),
            createdAt: _existing?.createdAt ?? now,
            updatedAt: now,
          ),
        );

    if (!mounted) return;

    showSnack(context, context.t('entry_saved'));
    context.pop();
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: context.t('delete_entry'),
      message: context.t('delete_entry_confirm'),
      confirmLabel: context.t('delete'),
      destructive: true,
    );

    if (!ok) return;

    await ref.read(journalProvider.notifier).delete(_existing!.id);

    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: _isNew ? context.t('new_entry') : context.t('edit_entry'),
      maxWidth: AppSizes.maxFormWidth,
      actions: [
        if (!_isNew)
          IconButton(
            tooltip: context.t('delete'),
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
      ],
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: context.t('date'),
                  prefixIcon: const Icon(Icons.calendar_today_outlined),
                ),
                child: Text(formatDate(_date)),
              ),
            ),

            const SizedBox(height: 16),

            AppTextField(
              controller: _title,
              label: context.t('entry_title'),
              maxLength: 60,
              validator: (v) =>
                  (v == null || v.trim().isEmpty)
                      ? context.t('required_field')
                      : null,
            ),

            const SizedBox(height: 8),

            Text(
              '${context.t('skin_feeling')}: ${_rating.round()}/5',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            Slider(
              value: _rating,
              min: 1,
              max: 5,
              divisions: 4,
              label: '${_rating.round()}',
              onChanged: (v) => setState(() => _rating = v),
            ),

            const SizedBox(height: 8),

            MultiChoiceFormField(
              label: context.t('observations'),
              options: optionsOf(
                context,
                'obs_',
                JournalEntry.observationKeys,
              ),
              initialValue: _existing?.observations ?? const [],
              onSaved: (v) => _observations = v ?? [],
            ),

            const SizedBox(height: 20),

            AppTextField(
              controller: _notes,
              label: context.t('notes'),
              minLines: 4,
              maxLines: 8,
              maxLength: 1000,
            ),

            const SizedBox(height: 16),

            FilledButton(
              onPressed: _save,
              child: Text(context.t('save')),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
