import 'dart:convert';

import '../core/database/local_db.dart';
import '../core/utils/json_utils.dart';
import '../models/routine.dart';
import '../models/skin_profile.dart';

/// Saved routines and the questionnaire answers.
class RoutineStore {
  final LocalDb db;

  RoutineStore(this.db);

  static const _profileKey = 'skin_profile';
  static const _activeKey = 'active_routine';

  List<Routine> routines() {
    final list = [for (final json in db.values(Boxes.routines)) Routine.fromJson(asMap(jsonDecode(json)))]
        .where((r) => r.id.isNotEmpty)
        .toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Future<void> save(Routine routine) => db.put(Boxes.routines, routine.id, jsonEncode(routine.toJson()));

  Future<void> delete(String id) => db.delete(Boxes.routines, id);

  String? activeId() => db.get(Boxes.meta, _activeKey);

  Future<void> setActive(String? id) =>
      id == null ? db.delete(Boxes.meta, _activeKey) : db.put(Boxes.meta, _activeKey, id);

  SkinProfile? profile() {
    final json = db.get(Boxes.profile, _profileKey);
    return json == null ? null : SkinProfile.fromJson(asMap(jsonDecode(json)));
  }

  Future<void> saveProfile(SkinProfile profile) => db.put(Boxes.profile, _profileKey, jsonEncode(profile.toJson()));
}
