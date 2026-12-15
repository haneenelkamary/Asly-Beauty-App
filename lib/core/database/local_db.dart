/// Names of the database "tables" (Hive boxes). Every value is one JSON string, so no code generation or
/// type adapters are needed and the same code works on Flutter Web (IndexedDB) and on Android.
class Boxes {
  Boxes._();

  static const products = 'products'; // local products (seed + admin created)
  static const overrides = 'overrides'; // local edits of API products
  static const apiCache = 'api_cache'; // API products saved for offline use
  static const favorites = 'favorites';
  static const routines = 'routines';
  static const journal = 'journal';
  static const profile = 'profile'; // questionnaire answers
  static const ingredients = 'ingredients';
  static const meta = 'meta'; // small flags: seeded, custom categories, active routine

  static const all = [products, overrides, apiCache, favorites, routines, journal, profile, ingredients, meta];
}

/// The tiny storage interface the stores need. [HiveLocalDb] is the real implementation; tests use an in-memory one.
abstract class LocalDb {
  String? get(String box, String key);
  Iterable<String> values(String box);
  Future<void> put(String box, String key, String json);
  Future<void> delete(String box, String key);
  Future<void> clear(String box);
}

/// Keeps everything in memory. Used by unit tests only.
class MemoryLocalDb implements LocalDb {
  final Map<String, Map<String, String>> _data = {};

  Map<String, String> _box(String name) => _data.putIfAbsent(name, () => {});

  @override
  String? get(String box, String key) => _box(box)[key];

  @override
  Iterable<String> values(String box) => _box(box).values.toList();

  @override
  Future<void> put(String box, String key, String json) async => _box(box)[key] = json;

  @override
  Future<void> delete(String box, String key) async => _box(box).remove(key);

  @override
  Future<void> clear(String box) async => _box(box).clear();
}
