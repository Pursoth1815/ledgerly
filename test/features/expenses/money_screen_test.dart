import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/design_system/components/loopd_card_chip.dart';
import 'package:loopd/design_system/components/loopd_ocean_card.dart';
import 'package:loopd/design_system/components/loopd_segmented.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/expenses/presentation/spending_parts.dart';

import 'money_seed.dart';

/// The Money tab on a phone-sized screen, over an in-memory database with a
/// made-up November (no real names or digits).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 10); // a Sunday

  Future<(LedgerEngine, List<BuildContext>)> pumpMoney(WidgetTester tester, {bool seed = true}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database, clock: () => now);
    await ledger.ensureDefaults();
    if (seed) await seedNovember(ledger);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final opened = <BuildContext>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), ledgerEngineProvider.overrideWithValue(ledger)],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: MoneyScreen(
            onOpenAccounts: (context) async => opened.add(context),
            lending: const Text('Lending here'),
            clock: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (ledger, opened);
  }

  Finder scrollable() => find.byType(Scrollable).first;

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.dragUntilVisible(finder, scrollable(), const Offset(0, -250));
    await tester.pumpAndSettle();
  }

  testWidgets("the month's total, split by method; a method with nothing is left out", (tester) async {
    await pumpMoney(tester);
    expect(find.bySemanticsLabel(RegExp(r'^Spent in November, ₹')), findsOneWidget);
    expect(find.text('Spent in November'), findsOneWidget, reason: 'the period on top of the card (round 42, R)');
    expect(find.byType(LoopdOceanCard), findsOneWidget);
    expect(find.byType(LoopdContactless), findsNothing, reason: 'no chip or waves (round 42, R)');
    expect(find.text('November 2026'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Spent in November, ₹9,140, UPI ₹2,140, Card ₹7,000'),
      findsOneWidget,
      reason: 'no cash spent, so no Cash',
    );
  });

  testWidgets('"Spent from" is a wallet of the accounts that spent; nothing scrolls sideways', (tester) async {
    await pumpMoney(tester);
    final wallet = find.byType(SpendWallet);
    await reveal(tester, wallet);
    final scrollsSideways = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.right);
    expect(scrollsSideways, findsNothing, reason: 'owner, 7 Dec 2026');
    expect(find.bySemanticsLabel(RegExp(r'^Cash, ₹')), findsNothing, reason: 'no cash spent, so no Cash card');
    final names = ['Primary', 'Savings', 'Kiwi'];
    final tops = [for (final name in names) tester.getTopLeft(find.bySemanticsLabel(RegExp('^$name, ₹'))).dy];
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i] - tops[i - 1], closeTo(SpendWallet.strip, 0.5), reason: 'each card shows one strip');
    }
  });

  testWidgets('a card in "Spent from" opens its own expenses; the tab is not filtered', (tester) async {
    await pumpMoney(tester);
    await reveal(tester, find.bySemanticsLabel('Kiwi, ₹7,000'));
    await tester.tap(find.bySemanticsLabel('Kiwi, ₹7,000'));
    await tester.pumpAndSettle();
    final sheet = tester.widget<SpendingSheet>(find.byType(SpendingSheet));
    expect(sheet.view, SpendingView.expenses);
    expect(sheet.sourceId, isNotNull);
    expect(
      find.bySemanticsLabel('Kiwi, ₹7,000, spent in November'),
      findsOneWidget,
      reason: "the sheet's card is Kiwi",
    );

    Navigator.of(tester.element(find.byType(SpendingSheet))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(SpendingSheet), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp(r'^Kiwi, ₹7,000, spent')),
      findsNothing,
      reason: 'the Money tab shows everything',
    );
    expect(find.text('Categories · Kiwi'), findsNothing);
  });

  testWidgets('Day and Week, stepping back; Later is off on the current period', (tester) async {
    await pumpMoney(tester);
    await tester.tap(find.bySemanticsLabel('Day'));
    await tester.pumpAndSettle();
    expect(find.text('Sunday, 15 November'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Spent today, ₹320,')), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Sunday, 15 November'), findsOneWidget, reason: 'nothing after today');

    await tester.tap(find.bySemanticsLabel('Earlier'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'^Spent yesterday, ₹')), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Later'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'^Spent today, ₹')), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Week'));
    await tester.pumpAndSettle();
    expect(find.text('9 – 15 November'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Spent this week, ₹')), findsOneWidget);
  });

  testWidgets('switching the period never blanks the screen while the new one loads', (tester) async {
    await pumpMoney(tester);
    for (final kind in ['Day', 'Week', 'Month']) {
      await tester.tap(find.bySemanticsLabel(kind));
      // The very next frame, before the new period has loaded.
      await tester.pump();
      expect(
        find.bySemanticsLabel(RegExp(r'^Spent (today|this week|in November), ₹')),
        findsOneWidget,
        reason: '$kind: the total stays on screen',
      );
      expect(find.text('Spent from'), findsOneWidget, reason: kind);
      await tester.pumpAndSettle();
    }
    expect(find.bySemanticsLabel(RegExp(r'^Spent in November, ₹')), findsOneWidget);
  });

  testWidgets('the top five categories, and Show all opens every one in a sheet', (tester) async {
    await pumpMoney(tester);
    await reveal(tester, find.bySemanticsLabel(RegExp(r'^Bills, ')));
    expect(find.bySemanticsLabel('Bills, ₹3,120, 34 percent'), findsOneWidget, reason: 'the largest, first');
    await reveal(tester, find.text('Show all 6'));
    await tester.tap(find.text('Show all 6'));
    await tester.pumpAndSettle();
    expect(find.byType(SpendingSheet), findsOneWidget);
    expect(find.text('November 2026 · 6 categories'), findsOneWidget);
    // The metal card: the total, then each method's (round 24, option B).
    expect(find.bySemanticsLabel(RegExp(r'^Spent in November, ₹9,140, UPI ₹[\d,]+, Card ₹')), findsOneWidget);
    expect(find.text('All accounts and cards'), findsNothing);
  });

  testWidgets('expenses by day, newest first; a refund of an October purchase counts in October', (tester) async {
    await pumpMoney(tester);
    await reveal(tester, find.byKey(MoneyScreen.listKey));
    expect(find.text('Today · Sun 15 Nov'), findsOneWidget);
    await reveal(tester, find.textContaining('Refund · Shoes'));
    expect(find.text('+₹2,499'), findsOneWidget);
    expect(find.text('Counts in Oct'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Spent in November, ₹9,140,')), findsNothing, reason: 'scrolled away');
  });

  testWidgets('tapping an expense opens Edit expense', (tester) async {
    await pumpMoney(tester);
    await reveal(tester, find.textContaining('Saravana Bhavan'));
    await tester.tap(find.textContaining('Saravana Bhavan'));
    await tester.pumpAndSettle();
    expect(find.text('Edit expense'), findsOneWidget);
  });

  testWidgets('Show all expenses lists every entry in the sheet', (tester) async {
    await pumpMoney(tester);
    await reveal(tester, find.text('Show all 12'));
    await tester.tap(find.text('Show all 12'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026 · 12 entries'), findsOneWidget);
  });

  testWidgets('the segments switch to Lending and back; the wallet opens Accounts and cards', (tester) async {
    final (_, opened) = await pumpMoney(tester);
    await tester.tap(find.bySemanticsLabel('Accounts and cards'));
    expect(opened, hasLength(1));
    await tester.tap(find.bySemanticsLabel('Lending'));
    await tester.pump();
    expect(find.text('Lending here'), findsOneWidget);
    expect(find.text('Spent from'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Expenses').first);
    await tester.pumpAndSettle();
    expect(find.text('Lending here'), findsNothing);
    expect(find.text('Spent from'), findsOneWidget);
  });

  testWidgets('the switch slides across, and each segment starts at its top', (tester) async {
    await pumpMoney(tester);
    final slider = find.descendant(
      of: find.byWidgetPredicate((widget) => widget is LoopdSegmented),
      matching: find.byType(AnimatedAlign),
    );
    final before = tester.state(slider);
    final list = find.byWidgetPredicate((widget) => widget is ListView && widget.scrollDirection == Axis.vertical);
    await tester.drag(list, const Offset(0, -40));
    await tester.pumpAndSettle();
    expect(tester.widget<ListView>(list).controller!.offset, greaterThan(0));

    await tester.tap(find.bySemanticsLabel('Lending'));
    await tester.pump(const Duration(milliseconds: 50));
    // The same slider moves, rather than a new one drawn in place.
    expect(tester.state(slider), same(before));
    final x = tester.getCenter(find.descendant(of: slider, matching: find.byType(AnimatedContainer))).dx;
    await tester.pumpAndSettle();
    final end = tester.getCenter(find.descendant(of: slider, matching: find.byType(AnimatedContainer))).dx;
    expect(x, lessThan(end), reason: 'still on its way');
    expect(tester.widget<ListView>(list).controller!.offset, 0);
  });

  testWidgets('with nothing spent, it says so', (tester) async {
    await pumpMoney(tester, seed: false);
    await reveal(tester, find.text('Nothing spent in this period.'));
    expect(find.text('Nothing spent in this period.'), findsOneWidget);
    expect(find.text('Spent from'), findsNothing, reason: 'no account spent anything');
    expect(find.byType(SpendWallet), findsNothing);
  });
}
