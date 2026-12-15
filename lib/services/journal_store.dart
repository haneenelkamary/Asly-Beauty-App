import 'dart:convert';

import '../core/database/local_db.dart';
import '../core/utils/json_utils.dart';
import '../models/journal_entry.dart';

class JournalStore {
  final LocalDb db;

  JournalStore(this.db);

  /// Newest day first.
  List<JournalEntry> entries() {
    final list = [for (final json in db.values(Boxes.journal)) JournalEntry.fromJson(asMap(jsonDecode(json)))]
        .where((e) => e.id.isNotEmpty)
        .toList();
    list.sort((a, b) => b.date != a.date ? b.date.compareTo(a.date) : b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> save(JournalEntry entry) => db.put(Boxes.journal, entry.id, jsonEncode(entry.toJson()));

  Future<void> delete(String id) => db.delete(Boxes.journal, id);
}
