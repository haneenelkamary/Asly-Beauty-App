import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/state_views.dart';
import '../../models/journal_entry.dart';
import '../../providers/journal_providers.dart';

/// Skin journal: a timeline of the entries saved in the local database.
class JournalScreen extends ConsumerWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(journalProvider);
    return PageScaffold(
      title: context.t('skin_journal'),
      maxWidth: 800,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.journalEdit('new')),
        icon: const Icon(Icons.add),
        label: Text(context.t('new_entry')),
      ),
      body: entries.isEmpty
          ? EmptyStateView(
              icon: Icons.edit_note,
              title: context.t('journal_empty'),
              message: context.t('journal_empty_hint'),
              actionLabel: context.t('new_entry'),
              onAction: () => context.push(Routes.journalEdit('new')),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: entries.length,
              itemBuilder: (context, i) => _TimelineItem(entry: entries[i], isLast: i == entries.length - 1),
            ),
    );
  }
}

class _TimelineItem extends ConsumerWidget {
  final JournalEntry entry;
  final bool isLast;

  const _TimelineItem({required this.entry, required this.isLast});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final day = entry.day;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 56,
            child: Column(
              children: [
                Text('${day.day}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: scheme.primary)),
                Text(context.t('month_${day.month}'), style: Theme.of(context).textTheme.bodySmall),
                Text(
                  '${day.year}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
                Expanded(
                  child: Center(child: Container(width: 2, color: isLast ? Colors.transparent : scheme.outlineVariant)),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: InkWell(
                  onTap: () => context.push(Routes.journalEdit(entry.id)),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(entry.title, style: Theme.of(context).textTheme.titleMedium)),
                            IconButton(
                              tooltip: context.t('delete'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                final ok = await confirmDialog(
                                  context,
                                  title: context.t('delete_entry'),
                                  message: context.t('delete_entry_confirm'),
                                  confirmLabel: context.t('delete'),
                                  destructive: true,
                                );
                                if (ok) await ref.read(journalProvider.notifier).delete(entry.id);
                              },
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            for (var s = 1; s <= 5; s++)
                              Icon(s <= entry.rating ? Icons.star : Icons.star_border, size: 18, color: scheme.primary),
                          ],
                        ),
                        if (entry.observations.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final o in entry.observations)
                                Chip(visualDensity: VisualDensity.compact, label: Text(labelOf(context, 'obs_', o))),
                            ],
                          ),
                        ],
                        if (entry.notes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(entry.notes, maxLines: 3, overflow: TextOverflow.ellipsis),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
