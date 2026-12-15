import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/database/hive_local_db.dart';
import 'providers/core_providers.dart';
import 'services/ingredient_store.dart';
import 'services/product_store.dart';
import 'services/settings_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Simple settings (SharedPreferences) and structured data (Hive database) are opened before the UI starts.
  final prefs = await SharedPreferences.getInstance();
  final db = await HiveLocalDb.open();

  // 2. First launch only: write the sample products and the ingredient library into the database.
  await ProductStore(db).seedIfNeeded();
  await IngredientStore(db).seedIfNeeded();

  runApp(
    ProviderScope(
      // A failed provider is not retried automatically: screens show their own error state with a Retry button.
      retry: (retryCount, error) => null,
      overrides: [localDbProvider.overrideWithValue(db), settingsStoreProvider.overrideWithValue(SettingsStore(prefs))],
      child: const AslyApp(),
    ),
  );
}
