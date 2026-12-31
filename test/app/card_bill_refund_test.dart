import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/features/expenses/expenses.dart';

import '../support/pump_loopd_app.dart';

/// A refund on a card's bill, as View expenses lists it (owner, 31 Dec
/// 2026). Made-up card, shops and amounts.
void main() {
  testWidgets('a refund after the bill is made lowers it, and sits inside its expense', (tester) async {
    late String kiwi;
    await pumpLoopdApp(
      tester,
      seed: (db) async {
        final ledger = LedgerEngine(db);
        await ledger.ensureDefaults();
        kiwi = await ledger.addAccount(
          kind: AccountKind.creditCard,
          name: 'Kiwi',
          bankName: 'YES BANK',
          last4: '4417',
          billDueDay: 18,
        );
        Future<String> spend(int rupees, String shop, DateTime at) => ledger.recordExpense(
          amountPaise: rupees * 100,
          method: PaymentMethod.creditCard,
          fundingAccountId: kiwi,
          categoryId: miscCategoryId,
          occurredAt: at,
          merchant: shop,
        );
        final bought = await spend(1540, 'LAKE MESS', DateTime(2025, 12, 10, 10));
        await spend(900, 'HILL STORES', DateTime(2025, 12, 20, 10));
        await ledger.recordRefund(
          originalId: bought,
          amountPaise: 40000,
          method: PaymentMethod.creditCard,
          destinationAccountId: kiwi,
          occurredAt: DateTime(2025, 12, 26, 12),
        );
      },
    );
    Future<void> open(DateTime from, DateTime last) async {
      unawaited(
        showBillExpensesSheet(tester.element(find.byType(LoopdTabBar)), accountId: kiwi, from: from, last: last),
      );
      await tester.pumpAndSettle();
    }

    await open(DateTime(2025, 11, 18), DateTime(2025, 12, 17));
    expect(find.text('₹1,140'), findsWidgets);
    expect(find.text('18 Nov – 17 Dec · 1 entry'), findsOneWidget);
    expect(find.text('LAKE MESS'), findsOneWidget);
    expect(find.text('₹400 refunded'), findsOneWidget);

    // The refund itself opens from its expense, to change or delete it.
    await tester.tap(find.text('LAKE MESS'));
    await tester.pumpAndSettle();
    final refund = find.bySemanticsLabel(RegExp(r'^Refund of ₹400, .*Edit$'));
    await tester.scrollUntilVisible(
      refund,
      200,
      scrollable: find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable)).first,
    );
    await tester.ensureVisible(refund);
    await tester.pumpAndSettle();
    await tester.tap(refund);
    await tester.pumpAndSettle();
    expect(find.text('Edit refund'), findsOneWidget);
    Navigator.of(tester.element(find.text('Edit refund'))).pop();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Edit expense'))).pop();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('On this bill'))).pop();
    await tester.pumpAndSettle();

    await open(DateTime(2025, 12, 18), DateTime(2026, 1, 17));
    expect(find.text('₹900'), findsWidgets);
    expect(find.text('18 Dec – 17 Jan · 1 entry'), findsOneWidget);
    expect(find.textContaining('Refund'), findsNothing, reason: 'it came off the bill before');
  });
}
