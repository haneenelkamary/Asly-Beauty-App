import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/local_db.dart';
import '../services/ingredient_store.dart';
import '../services/journal_store.dart';
import '../services/open_beauty_facts_service.dart';
import '../services/product_store.dart';
import '../services/routine_store.dart';
import '../services/settings_store.dart';

// `main()` opens the database and SharedPreferences before the app starts and overrides these two providers.
final localDbProvider = Provider<LocalDb>((ref) => throw UnimplementedError('localDbProvider must be overridden'));

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => throw UnimplementedError('settingsStoreProvider must be overridden'),
);

final productStoreProvider = Provider<ProductStore>((ref) => ProductStore(ref.watch(localDbProvider)));
final ingredientStoreProvider = Provider<IngredientStore>((ref) => IngredientStore(ref.watch(localDbProvider)));
final routineStoreProvider = Provider<RoutineStore>((ref) => RoutineStore(ref.watch(localDbProvider)));
final journalStoreProvider = Provider<JournalStore>((ref) => JournalStore(ref.watch(localDbProvider)));

final obfServiceProvider = Provider<OpenBeautyFactsService>((ref) => OpenBeautyFactsService());
