@Tags(['golden'])
library;

import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/expenses/expenses.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for splitting a bill (Phase 11, part 4, round 49: SP2 to
/// SP6), in both themes (Mac only). The names and amounts are made up, as in
/// the mockups.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 18, 21, 10);
  late LedgerEngine ledger;
  late String primary;
  late String kiwi;

  Future<void> pump(
    WidgetTester tester,
    Brightness brightness, {
    Future<String?> Function()? seed,
    bool money = false,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    ledger = LedgerEngine(database, clock: () => now);
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Primary',
      bankName: 'Federal Bank',
      last4: '2210',
      makeDefault: true,
    );
    kiwi = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankName: 'YES BANK',
      last4: '4417',
      makeDefault: true,
    );
    final expenseId = await seed?.call();
    final inbox = CaptureInboxEngine(database, ledger, clock: () => now);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: const Scaffold()),
      ),
    );
    final context = tester.element(find.byType(Scaffold));
    unawaited(
      money
          ? showAccountExpensesSheet(context, accountId: primary, clock: () => now)
          : showExpenseSheet(context, expenseId: expenseId, clock: () => now),
    );
    await tester.pumpAndSettle();
  }

  Future<String> split(int paise, Map<String, int> friends, {PaymentMethod method = PaymentMethod.upi}) =>
      ledger.recordSplit(
        billPaise: paise,
        method: method,
        fundingAccountId: method == PaymentMethod.creditCard ? kiwi : primary,
        categoryId: 'category-food',
        occurredAt: now.subtract(const Duration(hours: 1)),
        merchant: 'Saravana Bhavan',
        shares: [
          for (final MapEntry(key: person, value: amount) in friends.entries)
            BillShare(person: person, amountPaise: amount),
        ],
      );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    // The form is a lazy list: a row below the Split card isn't built yet.
    final form = find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable));
    if (finder.evaluate().isEmpty && form.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(finder, 200, scrollable: form.first);
    }
    await tester.ensureVisible(finder.last);
    await tester.pumpAndSettle();
    await tester.tap(finder.last);
    await tester.pumpAndSettle();
  }

  /// Types the amount and opens Split with [friends], all typed as new names.
  Future<void> openSplit(WidgetTester tester, String amount, List<String> friends, {String? method}) async {
    await tester.enterText(find.byKey(ExpenseSheet.amountFieldKey), amount);
    await tester.enterText(find.byKey(ExpenseSheet.merchantFieldKey), 'Saravana Bhavan');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    if (method != null) {
      await tap(tester, find.text(method));
      await tester.scrollUntilVisible(
        find.byKey(ExpenseSheet.splitKey),
        -200,
        scrollable: find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable)).first,
      );
    }
    await tap(tester, find.byKey(ExpenseSheet.splitKey));
    for (final name in friends) {
      await tap(tester, find.byKey(SplitSheet.addKey));
      await tester.enterText(find.byKey(SplitSheet.nameKey), name);
      await tester.pumpAndSettle();
      await tap(tester, find.text('+ Add $name'));
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  Future<void> closeKeyboard(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final name = brightness.name;

    testWidgets('SP2 and SP3, split equally, then the form with it, $name', (tester) async {
      await pump(tester, brightness, seed: () async => null);
      await openSplit(tester, '2100', ['Arun', 'Divya']);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/split_equal_$name.png'));
      await tap(tester, find.byKey(SplitSheet.useKey));
      await tap(tester, find.text('Food'));
      await tester.scrollUntilVisible(
        find.byKey(ExpenseSheet.amountFieldKey),
        -200,
        scrollable: find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/split_form_$name.png'));
    });

    testWidgets('SP4, paid by card, one share changed, $name', (tester) async {
      await pump(tester, brightness, seed: () async => null);
      await openSplit(tester, '3600', ['Arun', 'Divya'], method: 'Credit Card');
      await tester.enterText(find.byKey(SplitSheet.amountKey('Arun')), '1300');
      await closeKeyboard(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/split_card_$name.png'));
    });

    testWidgets('SP5, Money shows the bill until paid back, $name', (tester) async {
      await pump(
        tester,
        brightness,
        money: true,
        seed: () async {
          await split(210000, {'Arun': 70000, 'Divya': 70000});
          return null;
        },
      );
      expect(find.text('Split · ₹1,400 owed'), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/split_money_$name.png'));
    });

    testWidgets('SP6, edit the split later, with money paid back, $name', (tester) async {
      await pump(
        tester,
        brightness,
        seed: () async {
          final id = await split(360000, {'Arun': 120000, 'Divya': 120000});
          final arun = (await ledger.lending()).people.firstWhere((p) => p.name == 'Arun');
          await ledger.recordRepayment(personId: arun.id, amountPaise: 30000, toAccountId: primary, occurredAt: now);
          return id;
        },
      );
      await tap(tester, find.byKey(ExpenseSheet.splitKey));
      await closeKeyboard(tester);
      expect(find.text('Edit split'), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/split_edit_$name.png'));
    });
  }
}
