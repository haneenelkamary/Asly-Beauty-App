import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/routine.dart';
import '../models/skin_profile.dart';
import 'core_providers.dart';

/// The questionnaire answers (null until the questionnaire has been completed once).
class SkinProfileNotifier extends Notifier<SkinProfile?> {
  @override
  SkinProfile? build() => ref.read(routineStoreProvider).profile();

  Future<void> save(SkinProfile profile) async {
    final saved = SkinProfile.fromJson({...profile.toJson(), 'updatedAt': DateTime.now().millisecondsSinceEpoch});
    await ref.read(routineStoreProvider).saveProfile(saved);
    state = saved;
  }
}

final skinProfileProvider = NotifierProvider<SkinProfileNotifier, SkinProfile?>(SkinProfileNotifier.new);

class RoutinesNotifier extends Notifier<List<Routine>> {
  @override
  List<Routine> build() => ref.read(routineStoreProvider).routines();

  Future<void> save(Routine routine) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await ref.read(routineStoreProvider).save(routine.copyWith(updatedAt: now));
    state = ref.read(routineStoreProvider).routines();
  }

  Future<void> delete(String id) async {
    final store = ref.read(routineStoreProvider);
    await store.delete(id);
    if (store.activeId() == id) {
      await store.setActive(null);
      ref.invalidate(activeRoutineIdProvider);
    }
    state = store.routines();
  }
}

final routinesProvider = NotifierProvider<RoutinesNotifier, List<Routine>>(RoutinesNotifier.new);

class ActiveRoutineIdNotifier extends Notifier<String?> {
  @override
  String? build() => ref.read(routineStoreProvider).activeId();

  Future<void> set(String? id) async {
    await ref.read(routineStoreProvider).setActive(id);
    state = id;
  }
}

final activeRoutineIdProvider = NotifierProvider<ActiveRoutineIdNotifier, String?>(ActiveRoutineIdNotifier.new);

/// The routine marked as active, or the most recently saved one when none is marked.
final activeRoutineProvider = Provider<Routine?>((ref) {
  final routines = ref.watch(routinesProvider);
  if (routines.isEmpty) return null;
  final id = ref.watch(activeRoutineIdProvider);
  for (final r in routines) {
    if (r.id == id) return r;
  }
  return routines.first;
});
