import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/routing/route_paths.dart';

import '../support/pump_loopd_app.dart';

/// Shop history in the whole app (Phase 11, part 5, rounds 50 and 51): Top
/// shops on Spending trends opens one shop's page, and a payment there opens the expense.
/// Every name and amount is made up.
void main() {
  final now = DateTime.now();
  // Passed whatever the time is, and always in this month.
  final day = DateTime(now.year, now.month, now.day);
  final lastYear = DateTime(now.year - 1, 6, 10, 13);

  Future<void> start(WidgetTester tester) => pumpLoopdApp(
    tester,
    seed: (db) async {
      final ledger = LedgerEngine(db);
      await ledger.ensureDefaults();
      final primary = await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Primary',
        bankName: 'Federal Bank',
        bankCode: 'FEDBNK',
        last4: '2210',
        makeDefault: true,
      );
      Future<void> spend(String shop, int paise, {String category = 'category-food', DateTime? at}) =>
          ledger.recordExpense(
            amountPaise: paise,
            method: PaymentMethod.upi,
            fundingAccountId: primary,
            categoryId: category,
            occurredAt: at ?? day,
            merchant: shop,
          );
      await spend('Saravana Bhavan', 110000, at: lastYear);
      await spend('City Fuels', 210000, category: 'category-fuel');
      await spend('Green Leaf Cafe', 110000);
      await spend('Tea Point', 70000);
      await spend('Metro Rail', 20000, category: 'category-travel');
      // Capitals and spaces don't make another shop.
      await spend('saravana  bhavan', 120000);
      await spend('Saravana Bhavan', 130000);
    },
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Top shops on Spending trends opens a shop: its totals and every payment', (tester) async {
    await start(tester);
    GoRouter.of(tester.element(find.byType(LoopdTabBar))).push(RoutePaths.spendingTrends).ignore();
    await tester.pumpAndSettle();

    final saravana = find.bySemanticsLabel('Number 1, Saravana Bhavan, ₹2,500, 2 payments. Open');
    await tester.scrollUntilVisible(saravana, 200, scrollable: find.byType(Scrollable).hitTestable().first);
    expect(find.text('Saravana Bhavan is your number one.'), findsOneWidget);
    expect(find.bySemanticsLabel('Number 2, Green Leaf Cafe, ₹1,100, 1 payment. Open'), findsOneWidget);
    expect(find.bySemanticsLabel('Number 3, Tea Point, ₹700, 1 payment. Open'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'City Fuels')), findsNothing, reason: 'Fuel is not a shop');
    expect(find.bySemanticsLabel(RegExp(r'Metro Rail')), findsNothing, reason: 'three shops only');

    await tap(tester, saravana);
    expect(find.text('Saravana Bhavan'), findsOneWidget);
    expect(find.bySemanticsLabel('This month, ₹2,500, 2 payments'), findsOneWidget);
    expect(find.bySemanticsLabel('This year, ₹2,500, 2 payments'), findsOneWidget);
    expect(find.text('June ${now.year - 1}'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('₹1,100, Food')), findsOneWidget);

    await tap(tester, find.bySemanticsLabel(RegExp(r'₹1,300, Food .*\. Edit$')));
    expect(find.text('Edit expense'), findsOneWidget);
  });
}
