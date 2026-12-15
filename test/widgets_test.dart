import 'package:asly_beauty/app/localization/app_localizations.dart';
import 'package:asly_beauty/app/theme/app_theme.dart';
import 'package:asly_beauty/core/database/local_db.dart';
import 'package:asly_beauty/core/widgets/product_widgets.dart';
import 'package:asly_beauty/core/widgets/state_views.dart';
import 'package:asly_beauty/models/catalog_product.dart';
import 'package:asly_beauty/providers/core_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {String language = 'en', Brightness brightness = Brightness.light}) {
  return ProviderScope(
    overrides: [localDbProvider.overrideWithValue(MemoryLocalDb())],
    child: MaterialApp(
      theme: buildTheme(brightness),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('error view shows the localized message and the retry button works', (tester) async {
    var retried = 0;
    await tester.pumpWidget(_app(ErrorStateView(message: 'offline', onRetry: () => retried++)));
    expect(find.text('offline'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retried, 1);
  });

  testWidgets('Arabic switches the text and the direction to right-to-left', (tester) async {
    await tester.pumpWidget(
      _app(
        ErrorStateView(message: 'x', onRetry: () {}),
        language: 'ar',
      ),
    );
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    final direction = Directionality.of(tester.element(find.byType(ErrorStateView)));
    expect(direction, TextDirection.rtl);
  });

  testWidgets('product card shows name, source badge and an honest "price unavailable"', (tester) async {
    const product = CatalogProduct(
      key: 'local:1',
      source: ProductSource.local,
      name: 'Test Serum',
      brand: 'Brand',
      category: 'serum',
      isSeed: true,
    );
    await tester.pumpWidget(_app(const SizedBox(width: 220, height: 300, child: ProductCard(product: product))));
    expect(find.text('Test Serum'), findsOneWidget);
    expect(find.text('Local sample'), findsOneWidget);
    expect(find.text('Price unavailable'), findsOneWidget);
  });

  testWidgets('dark theme builds the same widgets without errors', (tester) async {
    await tester.pumpWidget(
      _app(
        const EmptyStateView(icon: Icons.search_off, title: 'Nothing here'),
        brightness: Brightness.dark,
      ),
    );
    expect(find.text('Nothing here'), findsOneWidget);
  });
}
