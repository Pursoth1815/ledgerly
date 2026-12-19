@Tags(['golden'])
library;

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/expenses/expenses.dart';

import '../../support/golden_fonts.dart';
import 'money_seed.dart';
import 'trends_seed.dart';

/// Visual tests for the spending trends page (round 46, 5e, option A, story
/// cards), in both themes, as one tall picture of the whole page (Mac only).
/// The data is made up. The Money tab's row (5d) is in the Money pictures.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 10);

  Future<void> pump(WidgetTester tester, Brightness brightness, Future<void> Function(LedgerEngine) seed) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database, clock: () => now);
    await ledger.ensureDefaults();
    await seed(ledger);
    // Tall enough for the whole page.
    tester.view.physicalSize = const Size(1080, 5500);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), ledgerEngineProvider.overrideWithValue(ledger)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: SpendingTrendsPage(clock: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final name = brightness.name;

    testWidgets('Spending trends, $name', (tester) async {
      await pump(tester, brightness, seedTrends);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/trends_$name.png'));
    });

    testWidgets('Spending trends in the first weeks, $name', (tester) async {
      await pump(tester, brightness, seedNovember);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/trends_first_weeks_$name.png'));
    });
  }
}
