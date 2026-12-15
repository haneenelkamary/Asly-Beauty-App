import 'package:flutter/material.dart';

import '../../app/localization/app_localizations.dart';
import '../../core/utils/labels.dart';
import '../../models/routine.dart';

String noteText(BuildContext context, RoutineNote note) {
  if (note.code == 'missing_step' && note.args.length == 2) {
    return context.t('note_missing_step', [
      labelOf(context, 'period_', note.args[0]),
      labelOf(context, 'step_', note.args[1]),
    ]);
  }
  return context.t('note_${note.code}', note.args);
}

/// The messages of the routine rules (warnings first). Every message is general guidance, not medical advice.
class RoutineNotes extends StatelessWidget {
  final List<RoutineNote> notes;

  const RoutineNotes({super.key, required this.notes});

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final sorted = [...notes]..sort((a, b) => (b.warning ? 1 : 0).compareTo(a.warning ? 1 : 0));
    return Column(
      children: [
        for (final n in sorted)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: n.warning ? scheme.errorContainer : scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    n.warning ? Icons.warning_amber_rounded : Icons.info_outline,
                    size: 20,
                    color: n.warning ? scheme.onErrorContainer : scheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      noteText(context, n),
                      style: TextStyle(color: n.warning ? scheme.onErrorContainer : scheme.onSurface),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
