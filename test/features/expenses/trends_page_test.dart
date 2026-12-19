import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/routing/route_paths.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/expenses/presentation/trends_page.dart' show SpendingTrendsRow;

import 'money_seed.dart';
import 'trends_seed.dart';

/// Spending trends (Phase 11, part 2, round 46): the row on Money (5d) and
/// the story cards page (5e), over a made-up half year.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 10); // a Sunday

  /// Money at /money with the trends page inside it, as `app/` routes them.
  Future<LedgerEngine> pump(
    WidgetTester tester,
    Future<void> Function(LedgerEngine)? seed, {
    String at = '/money',
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database, clock: () => now);
    await ledger.ensureDefaults();
    if (seed != null) await seed(ledger);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: RoutePaths.money,
          builder: (context, state) =>
              MoneyScreen(onOpenAccounts: (_) async {}, lending: const SizedBox.shrink(), clock: () => now),
          routes: [
            GoRoute(
              path: 'trends',
              builder: (context, state) => SpendingTrendsPage(clock: () => now),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), ledgerEngineProvider.overrideWithValue(ledger)],
        child: MaterialApp.router(theme: loopdTheme(Brightness.dark), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return ledger;
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.dragUntilVisible(finder, find.byType(Scrollable).first, const Offset(0, -250));
    await tester.pumpAndSettle();
  }

  group('the row on Money (5d)', () {
    testWidgets('sits under the card and opens the trends page', (tester) async {
      await pump(tester, seedTrends);
      expect(
        find.bySemanticsLabel(
          'Spending trends. ₹2,250 more than by 15 October. Shopping up ₹2,850. Saturday is your big day',
        ),
        findsOneWidget,
      );
      // Three story rings (round 47, B4).
      for (final text in ['▲ ₹2,250', 'than by 15 Oct', 'Shopping', '▲ ₹2,850', 'Saturday', 'your big day']) {
        expect(
          find.descendant(of: find.byKey(SpendingTrendsRow.rowKey), matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      final card = tester.getRect(find.bySemanticsLabel(RegExp(r'^Spent in November, ₹')));
      final row = tester.getRect(find.byKey(SpendingTrendsRow.rowKey));
      expect(row.top, greaterThan(card.bottom), reason: 'the Ocean card stays as it is, with the row under it');

      await tester.tap(find.byKey(SpendingTrendsRow.rowKey));
      await tester.pumpAndSettle();
      expect(find.text('MONTH BY MONTH'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byKey(SpendingTrendsRow.rowKey), findsOneWidget);
    });

    testWidgets('it stays this month whatever period Money shows', (tester) async {
      await pump(tester, seedTrends);
      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(find.text('▲ ₹2,250'), findsOneWidget);
    });

    testWidgets('with last month not recorded from its first day, it shows this month so far', (tester) async {
      // The Money seed starts on 28 October.
      await pump(tester, seedNovember);
      expect(find.text('Nov so far'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Spending trends\. November so far ₹9,140\. Bills is the biggest, ₹3,120\. ')),
        findsOneWidget,
        reason: 'no category moved, as there is nothing to compare with yet',
      );
    });

    testWidgets('it is hidden while nothing was ever spent', (tester) async {
      await pump(tester, null);
      expect(find.text('Spending trends'), findsNothing);
    });
  });

  group('the page (5e)', () {
    testWidgets('months: this month so far, the line and the average', (tester) async {
      await pump(tester, seedTrends, at: RoutePaths.spendingTrends);
      expect(find.text('November so far'), findsOneWidget);
      expect(find.text('₹21,690'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Spending each month: June ₹27,450, July ₹31,240, August ₹28,905, '
          'September ₹34,270, October ₹36,000, November ₹21,690',
        ),
        findsOneWidget,
      );
      expect(find.text('▲ ₹2,250 more than by 15 Oct'), findsOneWidget);
      // June was recorded from the 5th, so July to October make the average.
      expect(find.text('- - - average ₹32,604'), findsOneWidget);
    });

    testWidgets('categories: what went up and down most, then each one against 1 to 15 October', (tester) async {
      await pump(tester, seedTrends, at: RoutePaths.spendingTrends);
      await reveal(tester, find.text('THIS MONTH AGAINST LAST'));
      expect(find.text('Shopping is up ₹2,850.\nSnacks is down ₹590.'), findsOneWidget);
      expect(find.text('1 to 15 November, against 1 to 15 October'), findsOneWidget);
      await reveal(tester, find.bySemanticsLabel('Travel, ₹1,120, by 15 Oct ₹1,120'));
      expect(find.bySemanticsLabel('Shopping, ₹6,530, by 15 Oct ₹3,680'), findsOneWidget);
      expect(find.text('▲ ₹2,850'), findsOneWidget);
      expect(find.text('▼ ₹330'), findsOneWidget);
      expect(find.text('Same'), findsNWidgets(3));
    });

    testWidgets('weekdays: the biggest day, from the last 8 weeks', (tester) async {
      await pump(tester, seedTrends, at: RoutePaths.spendingTrends);
      await reveal(tester, find.text('An average day over the last 8 weeks'));
      expect(find.text('Saturday is your big day.\n₹1,840 on an average one.'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^An average day: Monday ₹1,235, Tuesday ₹560, ')), findsOneWidget);
    });

    testWidgets('in the first weeks it says when the comparison starts and since when days are averaged', (
      tester,
    ) async {
      await pump(tester, seedNovember, at: RoutePaths.spendingTrends);
      await reveal(tester, find.text('THIS MONTH SO FAR'));
      expect(find.text('Bills is the biggest so far.'), findsOneWidget);
      expect(
        find.text('From 1 December, each category is set against the same days of the month before.'),
        findsOneWidget,
      );
      expect(find.textContaining('▲'), findsNothing, reason: 'nothing to compare with yet');
      expect(find.textContaining('- - - average'), findsNothing, reason: 'October was recorded from the 28th only');
      await reveal(tester, find.text('An average day since 28 October'));
    });

    testWidgets('with nothing spent it says so', (tester) async {
      await pump(tester, null, at: RoutePaths.spendingTrends);
      expect(find.text('Nothing is spent yet. Your trends show here once expenses are added.'), findsOneWidget);
    });

    testWidgets('a new expense shows at once', (tester) async {
      final ledger = await pump(tester, seedTrends, at: RoutePaths.spendingTrends);
      await tester.runAsync(
        () => ledger.recordExpense(
          amountPaise: 13000,
          method: PaymentMethod.cash,
          fundingAccountId: SystemAccounts.cash,
          categoryId: 'category-food',
          occurredAt: DateTime(2026, 11, 15, 9),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('₹21,820'), findsOneWidget);
    });
  });
}
