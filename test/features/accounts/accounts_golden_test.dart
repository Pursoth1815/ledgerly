@Tags(['golden'])
library;

import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/account_example.dart';
import 'package:loopd/core/capture_inbox/bank_emails.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/sms_scanner.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/sms_capture_setting.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/accounts/accounts.dart';
import 'package:loopd/features/accounts/presentation/account_example_box.dart';
import 'package:loopd/features/accounts/presentation/add_account_sheet.dart';

import '../../support/fake_sms_api.dart';
import '../../support/golden_fonts.dart';

class _Scanner extends SmsScanner {
  _Scanner(AppDatabase db, LedgerEngine ledger, this._example)
    : super(FakeSmsApi(), CaptureInboxEngine(db, ledger), SmsCaptureSettingStore(db));

  final AccountExample _example;

  @override
  Future<AccountExample> findExample({required String bankCode, required String digits, bool Function()? stop}) async =>
      _example;
}

/// Visual tests for Accounts and cards and its Add sheet, in both themes
/// (Mac only). The data is made up, as in the mockups.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Returns the ids of Primary, Savings, Salary and Kiwi.
  Future<List<String>> seed(LedgerEngine ledger) async {
    Future<String> add(
      AccountKind kind,
      String name,
      String bank,
      String code,
      String last4, {
      bool makeDefault = false,
    }) => ledger.addAccount(
      kind: kind,
      name: name,
      bankName: bank,
      bankCode: code,
      last4: last4,
      makeDefault: makeDefault,
    );
    final primary = await add(AccountKind.bank, 'Primary', 'Federal Bank', 'FEDBNK', '2210', makeDefault: true);
    final savings = await add(AccountKind.bank, 'Savings', 'HDFC Bank', 'HDFCBK', '8124');
    final salary = await add(AccountKind.bank, 'Salary', 'ICICI Bank', 'ICICIT', '5530');
    final kiwi = await add(AccountKind.creditCard, 'Kiwi', 'YES BANK', 'YESBNK', '4417', makeDefault: true);
    await add(AccountKind.creditCard, 'Amazon Pay', 'ICICI Bank', 'ICICIT', '7781');
    Future<void> spend(int rupees, String from, PaymentMethod method, [DateTime? at]) => ledger.recordExpense(
      amountPaise: rupees * 100,
      method: method,
      fundingAccountId: from,
      categoryId: 'category-food',
      occurredAt: at ?? DateTime(2026, 11, 14, 13),
    );
    await spend(1830, primary, PaymentMethod.upi);
    await spend(2350, savings, PaymentMethod.upi);
    // ₹9,860 on the bill running now, day by day, after a bill of ₹18,200.
    for (final (month, day, rupees) in const [
      (10, 20, 18200),
      (11, 5, 900),
      (11, 6, 300),
      (11, 8, 1450),
      (11, 10, 700),
      (11, 11, 260),
      (11, 13, 2400),
      (11, 15, 850),
      (11, 16, 3000),
    ]) {
      await spend(rupees, kiwi, PaymentMethod.creditCard, DateTime(2026, month, day, 13));
    }
    await spend(650, SystemAccounts.cash, PaymentMethod.cash);
    return [primary, savings, salary, kiwi];
  }

  Future<void> pump(
    WidgetTester tester,
    Brightness brightness, {
    bool withData = true,
    AccountExample? example,
    bool bankEmails = false,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database, clock: () => DateTime(2026, 11, 1, 9));
    await ledger.ensureDefaults();
    final ids = withData ? await seed(ledger) : const <String>[];
    if (withData) await ledger.saveAccountDetails(ids[3], nickname: 'Kiwi', isDefault: true, billDueDay: 5);
    if (bankEmails) {
      // Made-up addresses (Phase 6): Primary and Kiwi share one.
      Future<void> email(String id, String name, String address, {bool isDefault = false, int? due}) =>
          ledger.saveAccountDetails(
            id,
            nickname: name,
            isDefault: isDefault,
            billDueDay: due,
            alertEmail: (address: address),
          );
      await email(ids[0], 'Primary', 'asha.k@example.com', isDefault: true);
      await email(ids[2], 'Salary', 'asha.work@example.com');
      await email(ids[3], 'Kiwi', 'asha.k@example.com', isDefault: true, due: 5);
    }
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          bankEmailsAvailableProvider.overrideWithValue(bankEmails),
          if (example != null) smsScannerProvider.overrideWithValue(_Scanner(database, ledger, example)),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: const Scaffold()),
      ),
    );
    unawaited(showAccountsSheet(tester.element(find.byType(Scaffold)), clock: () => DateTime(2026, 11, 17, 9)));
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final name = brightness.name;

    testWidgets('Accounts and cards, $name', (tester) async {
      await pump(tester, brightness);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/accounts_$name.png'));
    });

    testWidgets('Accounts and cards, scrolled, $name', (tester) async {
      await pump(tester, brightness);
      await tester.drag(
        find.descendant(of: find.byKey(AccountsSheet.stackKey), matching: find.byType(Scrollable)),
        const Offset(0, -110),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/accounts_scrolled_$name.png'));
    });

    testWidgets('A credit card opened, its details and bill due date, $name', (tester) async {
      await pump(tester, brightness);
      await tester.tapAt(tester.getTopLeft(find.bySemanticsLabel(RegExp(r'^Kiwi, ₹'))) + const Offset(120, 24));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/wallet_card_$name.png'));
      await tester.tap(find.text('Card details'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/card_details_$name.png'));
      await tester.tap(find.text('5th of every month ›'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/bill_due_$name.png'));
    });

    testWidgets('The Due date sheet (round 39, D2), $name', (tester) async {
      await pump(tester, brightness);
      await tester.tapAt(tester.getTopLeft(find.bySemanticsLabel(RegExp(r'^Kiwi, ₹'))) + const Offset(120, 24));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Card details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not set ›'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('One day more'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/bill_pay_$name.png'));
    });

    testWidgets('Card details with an alert email, and the Alert email sheet, $name', (tester) async {
      await pump(tester, brightness, bankEmails: true);
      await tester.tapAt(tester.getTopLeft(find.bySemanticsLabel(RegExp(r'^Kiwi, ₹'))) + const Offset(120, 24));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Card details'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/card_details_email_$name.png'));
      await tester.tap(find.text('asha.k@example.com ›'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/alert_email_$name.png'));
    });

    testWidgets('A bank account opened, $name', (tester) async {
      await pump(tester, brightness);
      await tester.tapAt(
        tester.getTopLeft(find.bySemanticsLabel(RegExp(r'^Primary, bank account'))) + const Offset(120, 24),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/wallet_bank_$name.png'));
    });

    testWidgets('Accounts and cards, empty, $name', (tester) async {
      await pump(tester, brightness, withData: false);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/accounts_empty_$name.png'));
    });

    testWidgets('Add bank account, searching, $name', (tester) async {
      await pump(tester, brightness, withData: false);
      await tester.tap(find.bySemanticsLabel('Add account or card'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'hd');
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/add_bank_$name.png'));
    });

    testWidgets('Add bank account, a bank not in the list, $name', (tester) async {
      await pump(tester, brightness, withData: false);
      await tester.tap(find.bySemanticsLabel('Add account or card'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'Zeta Bank');
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/add_bank_new_$name.png'));
      await tester.tap(find.text('Add “Zeta Bank” as a new bank'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/add_bank_new_chosen_$name.png'));
    });

    testWidgets('Add bank account, digits already saved, $name', (tester) async {
      await pump(tester, brightness);
      await tester.tap(find.bySemanticsLabel('Add account or card'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'hd');
      await tester.pumpAndSettle();
      await tester.tap(find.text('HDFC Bank').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '2210');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add account'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/add_bank_taken_$name.png'));
    });

    testWidgets('Add bank account, three digits and an example SMS, $name', (tester) async {
      final examples = {
        'found': AccountExample(
          ExampleStatus.matches,
          digits: '864',
          shown: 'Account XX864',
          receivedAt: DateTime(2026, 11, 28),
        ),
        'none': const AccountExample(ExampleStatus.none),
        'different': const AccountExample(ExampleStatus.different, digits: '927', shown: 'Account XX927'),
      };
      for (final MapEntry(key: state, value: example) in examples.entries) {
        await tester.pumpWidget(const SizedBox());
        await pump(tester, brightness, withData: false, example: example);
        await tester.tap(find.bySemanticsLabel('Add account or card'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'icici');
        await tester.pumpAndSettle();
        await tester.tap(find.text('ICICI Bank').last);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(AddAccountSheet.nicknameFieldKey), 'Salary');
        await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '864');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.pump(AccountExampleBox.pause);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Add account'));
        await tester.pumpAndSettle();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/add_bank_example_${state}_$name.png'));
      }
    });

    testWidgets('Add credit card, filled in, $name', (tester) async {
      await pump(tester, brightness, withData: false);
      await tester.tap(find.bySemanticsLabel('Add account or card'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Credit card'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'yes');
      await tester.pumpAndSettle();
      await tester.tap(find.text('YES BANK'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddAccountSheet.nicknameFieldKey), 'Kiwi');
      await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '4417');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/add_card_$name.png'));
    });
  }
}
