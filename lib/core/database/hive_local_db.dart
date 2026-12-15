import 'package:hive_ce_flutter/hive_flutter.dart';

import 'local_db.dart';

class HiveLocalDb implements LocalDb {
  final Map<String, Box<String>> _boxes;

  HiveLocalDb._(this._boxes);

  /// Opens every box. On the web Hive stores the data in the browser (IndexedDB), so it survives a page refresh.
  static Future<HiveLocalDb> open() async {
    await Hive.initFlutter();
    final boxes = <String, Box<String>>{};
    for (final name in Boxes.all) {
      boxes[name] = await Hive.openBox<String>('asly_$name');
    }
    return HiveLocalDb._(boxes);
  }

  Box<String> _box(String name) => _boxes[name]!;

  @override
  String? get(String box, String key) => _box(box).get(key);

  @override
  Iterable<String> values(String box) => _box(box).values;

  @override
  Future<void> put(String box, String key, String json) => _box(box).put(key, json);

  @override
  Future<void> delete(String box, String key) => _box(box).delete(key);

  @override
  Future<void> clear(String box) async {
    await _box(box).clear();
  }
}
