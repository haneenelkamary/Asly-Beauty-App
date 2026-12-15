import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/journal_entry.dart';
import 'core_providers.dart';

class JournalNotifier extends Notifier<List<JournalEntry>> {
  @override
  List<JournalEntry> build() => ref.read(journalStoreProvider).entries();

  Future<void> save(JournalEntry entry) async {
    await ref.read(journalStoreProvider).save(entry);
    state = ref.read(journalStoreProvider).entries();
  }

  Future<void> delete(String id) async {
    await ref.read(journalStoreProvider).delete(id);
    state = ref.read(journalStoreProvider).entries();
  }
}

final journalProvider = NotifierProvider<JournalNotifier, List<JournalEntry>>(JournalNotifier.new);
