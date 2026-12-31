import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/bank_emails.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/components/loopd_switch.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/accounts/accounts.dart';
import 'package:loopd/features/accounts/presentation/account_details_sheet.dart';
import 'package:loopd/features/accounts/presentation/add_account_sheet.dart';
import 'package:loopd/features/accounts/presentation/alert_email_sheet.dart';

/// The Accounts and cards sheet on a phone-sized screen, over an in-memory database.
/// Names and digits are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<LedgerEngine> pumpAccounts(
    WidgetTester tester, {
    Future<void> Function(LedgerEngine ledger)? seed,
    ViewAccountExpenses? onViewExpenses,
    bool bankEmails = false,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await seed?.call(ledger);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          bankEmailsAvailableProvider.overrideWithValue(bankEmails),
        ],
        child: MaterialApp(theme: loopdTheme(Brightness.dark), home: const Scaffold()),
      ),
    );
    unawaited(
      showAccountsSheet(
        tester.element(find.byType(Scaffold)),
        onViewExpenses: onViewExpenses,
        clock: () => DateTime(2026, 11, 17, 9),
      ),
    );
    await tester.pumpAndSettle();
    return ledger;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> tapAdd(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Add account or card'));
    await tester.pumpAndSettle();
  }

  LoopdButton button(WidgetTester tester, String label) =>
      tester.widget<LoopdButton>(find.byWidgetPredicate((w) => w is LoopdButton && w.label == label));

  testWidgets('starts with Cash alone, and offers to add an account or card', (tester) async {
    await pumpAccounts(tester);
    expect(find.bySemanticsLabel('Accounts and cards, ₹0 spent in November'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Cash, ₹0 spent')), findsOneWidget);
    expect(find.text('Update cash'), findsNothing);
    expect(find.text('Cash in hand'), findsNothing);
    expect(find.bySemanticsLabel('Add account or card'), findsOneWidget);
  });

  testWidgets('cards, accounts and Cash are three stacks, each under its title', (tester) async {
    await pumpAccounts(
      tester,
      seed: (ledger) async {
        await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankName: 'Federal Bank', last4: '2210');
        await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankName: 'YES BANK', last4: '4417');
      },
    );
    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final cards = top(find.text('Cards'));
    final kiwi = top(find.bySemanticsLabel(RegExp('^Kiwi')));
    final accounts = top(find.text('Accounts'));
    final primary = top(find.bySemanticsLabel(RegExp('^Primary')));
    expect([cards, kiwi, accounts, primary], orderedEquals([cards, kiwi, accounts, primary]..sort()));
    expect(accounts - kiwi, greaterThan(150), reason: 'the card stack ends before Accounts');
    final cash = top(find.bySemanticsLabel(RegExp(r'^Cash, ')));
    final cashTitle = top(find.text('Cash').first);
    expect([primary, cashTitle, cash], orderedEquals([primary, cashTitle, cash]..sort()));
    expect(cashTitle - primary, greaterThan(150), reason: 'the account stack ends before Cash');
  });

  testWidgets('adds a bank account picked from the searchable list', (tester) async {
    await pumpAccounts(tester);
    await tapAdd(tester);
    expect(find.text('Add bank account'), findsOneWidget);
    expect(button(tester, 'Add account').onTap, isNull, reason: 'no bank or digits yet');

    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'hd');
    await tester.pumpAndSettle();
    expect(find.text('HDFC Bank'), findsOneWidget);
    expect(find.text('HDFC Bank Credit Cards'), findsNothing);
    await tester.tap(find.text('HDFC Bank'));
    await tester.pumpAndSettle();
    expect(find.text('SMS from HDFCBK will be linked here, whatever the prefix.'), findsOneWidget);

    await tester.enterText(find.byKey(AddAccountSheet.nicknameFieldKey), 'Savings');
    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '81x24');
    await tester.pumpAndSettle();
    expect(find.text('•••• 8124'), findsOneWidget, reason: 'the preview shows digits only');
    await tapText(tester, 'Add account');

    expect(find.text('Added Savings'), findsOneWidget);
    expect(find.text('Savings'), findsOneWidget);
    expect(find.text('A/C •• 8124'), findsOneWidget);
    expect(find.text('Default'), findsNothing, reason: 'only when the switch is turned on');
  });

  testWidgets('finds SBI by its short name', (tester) async {
    await pumpAccounts(tester);
    await tapAdd(tester);
    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'sbi');
    await tester.pumpAndSettle();
    expect(find.text('State Bank of India (SBI)'), findsOneWidget);
  });

  testWidgets('the arrow and a tap outside a field put the keyboard away', (tester) async {
    await pumpAccounts(tester);
    await tapAdd(tester);
    bool focused(Key key) => tester
        .widget<EditableText>(find.descendant(of: find.byKey(key), matching: find.byType(EditableText)))
        .focusNode
        .hasFocus;

    await tester.tap(find.byKey(AddAccountSheet.bankFieldKey));
    await tester.pumpAndSettle();
    expect(focused(AddAccountSheet.bankFieldKey), isTrue);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await tester.pumpAndSettle();
    expect(focused(AddAccountSheet.bankFieldKey), isFalse, reason: 'the arrow closes the keyboard');

    await tester.tap(find.byKey(AddAccountSheet.nicknameFieldKey));
    await tester.pumpAndSettle();
    expect(focused(AddAccountSheet.nicknameFieldKey), isTrue);
    await tester.tap(find.text('Bank'));
    await tester.pumpAndSettle();
    expect(focused(AddAccountSheet.nicknameFieldKey), isFalse, reason: 'a tap outside the field closes it');
  });

  testWidgets('the default switch starts off, even for the first account', (tester) async {
    final ledger = await pumpAccounts(tester);
    await tapAdd(tester);
    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'hd');
    await tester.pumpAndSettle();
    await tester.tap(find.text('HDFC Bank'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '8124');
    await tester.tap(find.byType(LoopdSwitch));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add account');
    final saved = (await tester.runAsync(() => ledger.watchAccounts(AccountKind.bank).first))!.single;
    expect(saved.isDefault, isTrue, reason: 'turned on by hand');
  });

  testWidgets('adds a credit card from a bank typed by hand; the nickname falls back to it', (tester) async {
    await pumpAccounts(tester);
    await tapAdd(tester);
    await tester.tap(find.text('Credit card'));
    await tester.pumpAndSettle();
    expect(find.text('Add credit card'), findsWidgets);

    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'Zeta Bank');
    await tester.pumpAndSettle();
    await tapText(tester, 'Add “Zeta Bank” as a new bank');
    expect(
      find.text('This bank is not in the list yet, so its SMS are not linked. You can still add its expenses by hand.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '1234');
    await tester.pumpAndSettle();
    await tapText(tester, 'Add card');

    expect(find.text('Added Zeta Bank'), findsOneWidget);
    expect(find.text('•••• 1234'), findsOneWidget);
  });

  testWidgets('the type switch turns the sheet into the other kind', (tester) async {
    await pumpAccounts(tester);
    await tapAdd(tester);
    await tester.tap(find.text('Credit card'));
    await tester.pumpAndSettle();
    expect(find.text('Add credit card'), findsOneWidget);
    expect(find.text('Default credit card'), findsOneWidget);
  });

  testWidgets('digits already saved are flagged as you type, for each kind apart', (tester) async {
    await pumpAccounts(
      tester,
      seed: (ledger) => ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Primary',
        bankName: 'Federal Bank',
        bankCode: 'FEDBNK',
        last4: '2210',
      ),
    );
    await tapAdd(tester);
    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'hd');
    await tester.pumpAndSettle();
    await tester.tap(find.text('HDFC Bank'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '2210');
    await tester.pumpAndSettle();
    const taken = 'Primary already ends ••2210. Each bank account needs its own digits.';
    expect(find.text(taken), findsOneWidget, reason: 'another bank, the same digits');
    expect(button(tester, 'Add account').onTap, isNull);

    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '2211');
    await tester.pumpAndSettle();
    expect(find.text(taken), findsNothing);
    expect(button(tester, 'Add account').onTap, isNotNull);

    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '2210');
    await tester.tap(find.text('Credit card'));
    await tester.pumpAndSettle();
    expect(find.textContaining('already ends'), findsNothing, reason: 'cards are checked apart from bank accounts');
    expect(button(tester, 'Add card').onTap, isNotNull);
  });

  Future<void> seedWallet(LedgerEngine ledger) async {
    final primary = await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Primary',
      bankName: 'Federal Bank',
      bankCode: 'FEDBNK',
      last4: '2210',
      makeDefault: true,
    );
    final kiwi = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankName: 'YES BANK',
      bankCode: 'YESBNK',
      last4: '4417',
      billDueDay: 5,
      makeDefault: true,
    );
    Future<void> spend(int rupees, String from, PaymentMethod method) => ledger.recordExpense(
      amountPaise: rupees * 100,
      method: method,
      fundingAccountId: from,
      categoryId: 'category-food',
      occurredAt: DateTime(2026, 11, 10, 13),
    );
    await spend(1500, primary, PaymentMethod.upi);
    await spend(6000, kiwi, PaymentMethod.creditCard);
    await spend(2000, kiwi, PaymentMethod.creditCard);
    await spend(500, SystemAccounts.cash, PaymentMethod.cash);
  }

  Finder card(String name) => find.bySemanticsLabel(RegExp('^$name, (₹|bank account)'));

  Future<void> openCard(WidgetTester tester, String name) async {
    // Near the top: the rest of a stacked card is under the next one.
    await tester.tapAt(tester.getTopLeft(card(name)) + const Offset(120, 24));
    await tester.pumpAndSettle();
  }

  testWidgets('a toast shows at the top of the screen', (tester) async {
    await pumpAccounts(tester);
    await tapAdd(tester);
    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'hd');
    await tester.pumpAndSettle();
    await tester.tap(find.text('HDFC Bank'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '8124');
    await tester.pumpAndSettle();
    await tapText(tester, 'Add account');
    final toast = find.text('Added HDFC Bank');
    expect(tester.getTopLeft(toast).dy, lessThan(120), reason: 'under the status bar, not by the tab bar');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(toast, findsNothing, reason: 'it leaves by itself');
  });

  testWidgets('the wallet shows the month, a card its bill, Cash the month, and a bank account no amount', (
    tester,
  ) async {
    await pumpAccounts(tester, seed: seedWallet);
    expect(find.bySemanticsLabel('Accounts and cards, ₹10,000 spent in November'), findsOneWidget);
    expect(find.bySemanticsLabel('Kiwi, ₹8,000 spent since 5 Nov, due 5 Dec'), findsOneWidget);
    expect(find.text('5 Nov – 4 Dec'), findsOneWidget, reason: 'the tag says the bill\'s days');
    expect(find.bySemanticsLabel('Primary, bank account ending 2210'), findsOneWidget);
    expect(find.text('₹1,500'), findsNothing, reason: 'a bank account shows no amount');
    expect(find.bySemanticsLabel('Cash, ₹500 spent this month'), findsOneWidget);
    expect(find.textContaining('balance'), findsNothing);
  });

  group('a card with a billing date counts from the last one', () {
    Future<String> seedBill(LedgerEngine ledger, {int? billDueDay = 5}) async {
      final kiwi = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Kiwi',
        bankName: 'YES BANK',
        last4: '4417',
        billDueDay: billDueDay,
      );
      Future<void> spend(int rupees, DateTime at) => ledger.recordExpense(
        amountPaise: rupees * 100,
        method: PaymentMethod.creditCard,
        fundingAccountId: kiwi,
        categoryId: 'category-food',
        occurredAt: at,
      );
      await spend(700, DateTime(2026, 11, 5, 20)); // the last billing date: the bill's first day
      await spend(300, DateTime(2026, 11, 6, 9));
      await spend(900, DateTime(2026, 10, 28, 9)); // last month, also the bill before
      await spend(400, DateTime(2026, 11, 16, 9));
      return kiwi;
    }

    testWidgets('the card and its details show the bill; the banner the month', (tester) async {
      await pumpAccounts(tester, seed: seedBill);
      expect(find.bySemanticsLabel('Accounts and cards, ₹1,400 spent in November'), findsOneWidget);
      expect(find.bySemanticsLabel('Kiwi, ₹1,400 spent since 5 Nov, due 5 Dec'), findsOneWidget);
      await openCard(tester, 'Kiwi');
      expect(
        find.bySemanticsLabel(
          'This bill closes in 18 days, on 5 Dec, ₹1,400, 3 expenses, 100% of your spending, '
          'At this pace it will reach about ₹3,200, Last bill ₹900',
        ),
        findsOneWidget,
      );
    });

    testWidgets("on the billing date a new bill starts: the day's spending is the next bill's", (tester) async {
      await pumpAccounts(tester, seed: (ledger) => seedBill(ledger, billDueDay: 17));
      expect(find.bySemanticsLabel('Kiwi, ₹0 spent since 17 Nov, due today'), findsOneWidget);
      await openCard(tester, 'Kiwi');
      expect(
        find.bySemanticsLabel(
          'This bill closes in 30 days, on 17 Dec, ₹0, 0 expenses, 0% of your spending, Last bill ₹2,300',
        ),
        findsOneWidget,
        reason: 'no guess on its first day',
      );
    });

    testWidgets('without a billing date the card shows the month', (tester) async {
      await pumpAccounts(tester, seed: (ledger) => seedBill(ledger, billDueDay: null));
      expect(find.bySemanticsLabel('Kiwi, ₹1,400 spent this month'), findsOneWidget);
      expect(find.text('Credit card'), findsOneWidget);
      await openCard(tester, 'Kiwi');
      expect(
        find.bySemanticsLabel(RegExp('^Spent in November, ₹1,400')),
        findsOneWidget,
        reason: 'its ring, not a bill',
      );
    });

    testWidgets('View expenses opens the bill, its billing date to the day before the next', (tester) async {
      final viewed = <(String, DateTime?, DateTime?)>[];
      String? id;
      await pumpAccounts(
        tester,
        seed: (ledger) async => id = await seedBill(ledger),
        onViewExpenses: (_, accountId, {bill}) async => viewed.add((accountId, bill?.from, bill?.last)),
      );
      await openCard(tester, 'Kiwi');
      await tester.tap(find.text('View expenses'));
      await tester.pumpAndSettle();
      expect(viewed, [(id!, DateTime(2026, 11, 5), DateTime(2026, 12, 4))]);
    });
  });

  group('the floating Add button', () {
    late Finder add;
    final stack = find.byKey(AccountsSheet.stackKey);

    Future<void> seedMany(LedgerEngine ledger) async {
      for (var i = 0; i < 12; i++) {
        await ledger.addAccount(
          kind: AccountKind.bank,
          name: 'Bank $i',
          bankName: 'Federal Bank',
          last4: '${3301 + i}',
        );
      }
    }

    testWidgets('waits for most of the deal, then rises quickly from the bottom, fast then slow', (tester) async {
      await pumpAccounts(tester, seed: seedMany);
      add = find.bySemanticsLabel('Add account or card');
      final place = tester.getRect(add);
      final screen = tester.getSize(find.byType(MaterialApp));
      expect(place.right, closeTo(screen.width - 20 - 15, 0.5));
      expect(tester.getRect(stack).bottom - place.bottom, closeTo(30, 0.5));
      Navigator.of(tester.element(stack)).pop();
      await tester.pumpAndSettle();

      unawaited(showAccountsSheet(tester.element(find.byType(Scaffold)), clock: () => DateTime(2026, 11, 17, 9)));
      await tester.pump();
      // The cards take a second to deal in; Add waits for just over half of
      // it (owner, 12 Dec 2026: a little faster).
      for (var ms = 0; ms < 500; ms += 100) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(add, findsNothing, reason: 'at $ms ms the cards have only begun');
      }
      final tops = <double>[];
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (add.evaluate().isEmpty) continue;
        tops.add(tester.getTopLeft(add).dy);
        expect(tester.getTopLeft(add).dx, closeTo(place.left, 0.5), reason: 'it only moves up');
      }
      expect(tops.first, greaterThan(place.top + 40), reason: 'it starts below its place');
      expect(tops.last, closeTo(place.top, 0.5));
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], lessThanOrEqualTo(tops[i - 1]), reason: 'it never goes back down');
      }
      // In place well before the cards finish: the rise takes under 300 ms.
      expect(tops.length, greaterThan(18));
      expect(tops[18], closeTo(place.top, 0.5));
      // Most of the way in the first part, and the rest slowly.
      final third = tops[6];
      expect(tops.first - third, greaterThan(third - place.top));
      await tester.pumpAndSettle();
    });

    testWidgets('stays in place while the cards scroll, and the last card scrolls clear of it', (tester) async {
      await pumpAccounts(tester, seed: seedMany);
      add = find.bySemanticsLabel('Add account or card');
      final place = tester.getRect(add);
      final firstTop = tester.getTopLeft(card('Bank 0')).dy;
      final cards = find.descendant(of: stack, matching: find.byType(Scrollable)).first;
      await tester.drag(cards, const Offset(0, -90));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(card('Bank 0')).dy, lessThan(firstTop));
      expect(tester.getRect(add), place);
      // What is cut off at the top is round, like the cards.
      expect(tester.widget<ClipRRect>(stack).borderRadius, const BorderRadius.vertical(top: Radius.circular(22)));
      await tester.drag(cards, const Offset(0, -2100));
      await tester.pumpAndSettle();
      expect(tester.getRect(card('Cash')).bottom, lessThanOrEqualTo(place.top));
      await tapAdd(tester);
      expect(find.text('Add bank account'), findsOneWidget);
    });

    testWidgets('goes when a card opens, and comes back after Back', (tester) async {
      await pumpAccounts(tester, seed: seedMany);
      add = find.bySemanticsLabel('Add account or card');
      final place = tester.getRect(add);
      final at = tester.getTopLeft(card('Bank 3'));
      await tester.tapAt(at + const Offset(110, 24));
      await tester.pumpAndSettle();
      expect(add, findsNothing);
      await tester.tap(find.bySemanticsLabel('Back to all accounts and cards'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(add, findsNothing, reason: 'the cards are still coming back');
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(card('Bank 3')), at);
      expect(tester.getRect(add), place);
    });

    testWidgets('a card opened while they deal in keeps it away', (tester) async {
      await pumpAccounts(tester, seed: seedMany);
      add = find.bySemanticsLabel('Add account or card');
      Navigator.of(tester.element(stack)).pop();
      await tester.pumpAndSettle();
      unawaited(showAccountsSheet(tester.element(find.byType(Scaffold)), clock: () => DateTime(2026, 11, 17, 9)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.tapAt(tester.getTopLeft(card('Bank 0')) + const Offset(110, 24));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Back to all accounts and cards'), findsOneWidget);
      expect(add, findsNothing);
    });
  });

  testWidgets('a card opens with its details and no other card; Back returns the stack', (tester) async {
    await pumpAccounts(tester, seed: seedWallet);
    await openCard(tester, 'Kiwi');
    expect(
      find.bySemanticsLabel(
        'This bill closes in 18 days, on 5 Dec, ₹8,000, 2 expenses, 80% of your spending, '
        'At this pace it will reach about ₹18,500',
      ),
      findsOneWidget,
    );
    expect(find.text('Last bill'), findsNothing, reason: 'nothing was spent on it');
    expect(find.text('View expenses'), findsOneWidget);
    expect(find.text('Card details'), findsOneWidget);
    expect(card('Primary'), findsNothing, reason: 'the others have gone');
    expect(card('Cash'), findsNothing);
    expect(find.bySemanticsLabel('Add account or card').hitTestable(), findsNothing);
    final top = tester.getTopLeft(card('Kiwi')).dy;
    expect(tester.getTopLeft(find.bySemanticsLabel(RegExp('^This bill '))).dy, greaterThan(top + 176));

    await tester.tap(find.bySemanticsLabel('Back to all accounts and cards'));
    await tester.pumpAndSettle();
    expect(find.text('View expenses'), findsNothing);
    expect(card('Primary'), findsOneWidget);
    expect(card('Cash'), findsOneWidget);
  });

  testWidgets('the phone\'s back closes the open card first, then the sheet', (tester) async {
    await pumpAccounts(tester, seed: seedWallet);
    await openCard(tester, 'Primary');
    expect(find.text('Account details'), findsOneWidget);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(AccountsSheet), findsOneWidget);
    expect(card('Kiwi'), findsOneWidget, reason: 'back at the stack');

    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(AccountsSheet), findsNothing);
  });

  testWidgets('Cash has View expenses and no details, and View expenses names the account', (tester) async {
    final viewed = <String>[];
    await pumpAccounts(tester, seed: seedWallet, onViewExpenses: (_, id, {bill}) async => viewed.add(id));
    await openCard(tester, 'Cash');
    expect(find.text('Account details'), findsNothing);
    expect(find.text('Card details'), findsNothing);
    await tester.tap(find.text('View expenses'));
    await tester.pumpAndSettle();
    expect(viewed, [SystemAccounts.cash]);
  });

  testWidgets('View expenses on an account with none this month says so instead', (tester) async {
    final viewed = <String>[];
    await pumpAccounts(
      tester,
      seed: (ledger) => ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Savings',
        bankName: 'HDFC Bank',
        bankCode: 'HDFCBK',
        last4: '5520',
      ),
      onViewExpenses: (_, id, {bill}) async => viewed.add(id),
    );
    await openCard(tester, 'Savings');
    await tester.tap(find.text('View expenses'));
    await tester.pump();
    expect(find.text('No expenses on Savings this month'), findsOneWidget);
    expect(viewed, isEmpty);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('Details change the nickname, due date and default', (tester) async {
    final ledger = await pumpAccounts(tester, seed: seedWallet);
    await openCard(tester, 'Kiwi');
    await tester.tap(find.text('Card details'));
    await tester.pumpAndSettle();
    expect(find.text('YES BANK'), findsWidgets);
    expect(button(tester, 'Save changes').onTap, isNull, reason: 'nothing changed yet');

    await tester.enterText(find.byKey(AccountDetailsSheet.nicknameKey), 'My Kiwi');
    await tester.pumpAndSettle();
    await tapText(tester, '5th of every month ›');
    await tester.tap(find.bySemanticsLabel('Day 20'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Next billing date 20 Nov'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('20th of every month ›'), findsOneWidget);
    await tester.tap(find.byType(LoopdSwitch).first);
    await tester.pumpAndSettle();
    await tapText(tester, 'Save changes');
    expect(find.text('Saved changes'), findsOneWidget);

    final saved = (await tester.runAsync(() => ledger.watchAccounts(AccountKind.creditCard).first))!.single;
    expect((saved.nickname, saved.billDueDay, saved.isDefault, saved.last4), ('My Kiwi', 20, false, '4417'));
    expect(
      find.bySemanticsLabel(RegExp('^This bill closes in 3 days, on 20 Nov')),
      findsOneWidget,
      reason: 'the open card follows',
    );
  });

  testWidgets('Details set a due date as days after the billing date (round 39, D1 and D2)', (tester) async {
    final ledger = await pumpAccounts(tester, seed: seedWallet);
    await openCard(tester, 'Kiwi');
    await tester.tap(find.text('Card details'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Not set ›');
    // 17 Nov. Not set, the bill made on 5 Nov was due that day: the next is shown.
    expect(find.bySemanticsLabel('Due date not set'), findsOneWidget);
    expect(find.bySemanticsLabel('Bill of 5 Nov to 4 Dec, due 5 Dec'), findsOneWidget);
    // From 18 days, the bill made on 5 Nov is still to pay by its due date.
    await tester.tap(find.bySemanticsLabel('One day more'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('19 days later than the billing date'), findsOneWidget);
    expect(find.bySemanticsLabel('Bill of 5 Oct to 4 Nov, due 24 Nov'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('One day fewer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('18 days later ›'), findsOneWidget);
    await tapText(tester, 'Save changes');

    final saved = (await tester.runAsync(() => ledger.watchAccounts(AccountKind.creditCard).first))!.single;
    expect((saved.billDueDay, saved.billPayDays), (5, 18));
    expect(find.bySemanticsLabel(RegExp('^This bill closes in 18 days, on 5 Dec')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('due 23 Dec')), findsOneWidget, reason: 'the card says when to pay');
  });

  testWidgets('Details change the bank and digits; the same account keeps its expenses', (tester) async {
    final ledger = await pumpAccounts(tester, seed: seedWallet);
    await openCard(tester, 'Kiwi');
    await tester.tap(find.text('Card details'));
    await tester.pumpAndSettle();
    expect(find.text('SMS from YESBNK ending 4417 are linked here.'), findsOneWidget);

    await tester.tap(find.byKey(AccountDetailsSheet.bankRowKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AccountDetailsSheet.bankSearchKey), 'feder');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Federal Bank'));
    await tester.pumpAndSettle();
    expect(find.text('SMS from FEDBNK ending 4417 are linked here.'), findsOneWidget);

    await tester.enterText(find.byKey(AccountDetailsSheet.last4Key), '77');
    await tester.pumpAndSettle();
    expect(find.text('Enter the last four digits to link SMS from FEDBNK.'), findsOneWidget);
    expect(button(tester, 'Save changes').onTap, isNull, reason: 'the digits are not complete');
    await tester.enterText(find.byKey(AccountDetailsSheet.last4Key), '7781');
    await tester.pumpAndSettle();
    expect(find.text('SMS from FEDBNK ending 7781 are linked here.'), findsOneWidget);
    await tapText(tester, 'Save changes');
    expect(find.text('Saved changes'), findsOneWidget);

    final saved = (await tester.runAsync(() => ledger.watchAccounts(AccountKind.creditCard).first))!.single;
    expect((saved.nickname, saved.bankName, saved.bankCode, saved.last4), ('Kiwi', 'Federal Bank', 'FEDBNK', '7781'));
    expect(find.bySemanticsLabel(RegExp('₹8,000, 2 expenses, 80% of your spending')), findsOneWidget);
  });

  testWidgets('Details block digits another account of the same kind uses', (tester) async {
    await pumpAccounts(
      tester,
      seed: (ledger) async {
        await seedWallet(ledger);
        await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankName: 'Indian Bank', last4: '8124');
      },
    );
    await openCard(tester, 'Primary');
    await tester.tap(find.text('Account details'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AccountDetailsSheet.last4Key), '8124');
    await tester.pumpAndSettle();
    expect(find.text('Savings already ends ••8124. Each bank account needs its own digits.'), findsOneWidget);
    expect(button(tester, 'Save changes').onTap, isNull);
  });

  testWidgets('Details take three digits for a bank account, and check its bank for the same ending', (tester) async {
    final ledger = await pumpAccounts(
      tester,
      seed: (ledger) async {
        await seedWallet(ledger);
        await ledger.addAccount(
          kind: AccountKind.bank,
          name: 'Joint',
          bankName: 'ICICI Bank',
          bankCode: 'ICICIT',
          last4: '7742',
        );
      },
    );
    await openCard(tester, 'Primary');
    await tester.tap(find.text('Account details'));
    await tester.pumpAndSettle();
    expect(find.text('Last 3 or 4 digits'), findsOneWidget);
    await tester.enterText(find.byKey(AccountDetailsSheet.last4Key), '74');
    await tester.pumpAndSettle();
    expect(find.text('Enter the last 3 or 4 digits to link SMS from FEDBNK.'), findsOneWidget);
    await tester.enterText(find.byKey(AccountDetailsSheet.last4Key), '742');
    await tester.pumpAndSettle();
    expect(find.text('SMS from FEDBNK ending 742 are linked here.'), findsOneWidget);
    expect(button(tester, 'Save changes').onTap, isNotNull, reason: 'another bank');

    await tester.tap(find.byKey(AccountDetailsSheet.bankRowKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AccountDetailsSheet.bankSearchKey), 'icici');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('ICICI Bank').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Joint at this bank already ends ••7742. Enter all 4 digits so Loopd can tell them apart.'),
      findsOneWidget,
    );
    expect(button(tester, 'Save changes').onTap, isNull);
    await tester.enterText(find.byKey(AccountDetailsSheet.last4Key), '864');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save changes');
    final saved = (await tester.runAsync(() => ledger.watchAccounts(AccountKind.bank).first))!;
    expect(saved.firstWhere((a) => a.nickname == 'Primary').last4, '864');
  });

  testWidgets('removing the open account asks once, then returns to the stack', (tester) async {
    final ledger = await pumpAccounts(tester, seed: seedWallet);
    await openCard(tester, 'Primary');
    await tester.tap(find.text('Account details'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Remove account');
    expect(find.text('Remove Primary?'), findsOneWidget);
    await tapText(tester, 'Keep');
    await tapText(tester, 'Remove account');
    await tapText(tester, 'Remove');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pumpAndSettle();
    expect(find.text('Removed Primary'), findsOneWidget);
    expect(find.text('View expenses'), findsNothing);
    expect(card('Primary'), findsNothing);
    expect(card('Kiwi'), findsOneWidget);
    expect((await tester.runAsync(() => ledger.watchAccounts(AccountKind.bank).first))!, isEmpty);
  });

  testWidgets('a new credit card can have a due date; a bank account does not offer one', (tester) async {
    final ledger = await pumpAccounts(tester);
    await tapAdd(tester);
    expect(find.text('Billing date'), findsNothing);
    await tester.tap(find.text('Credit card'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'YES');
    await tester.pumpAndSettle();
    await tester.tap(find.text('YES BANK').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AddAccountSheet.nicknameFieldKey), 'Kiwi');
    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '4417');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapText(tester, 'Optional ›');
    await tester.tap(find.bySemanticsLabel('Day 5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add card');
    final saved = (await tester.runAsync(() => ledger.watchAccounts(AccountKind.creditCard).first))!.single;
    expect(saved.billDueDay, 5);
  });

  group('Alert email (Phase 6, mockup E6)', () {
    Future<void> openAlertEmail(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(AlertEmailRow.rowKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AlertEmailRow.rowKey));
      await tester.pumpAndSettle();
    }

    testWidgets('is not offered in the store build', (tester) async {
      await pumpAccounts(tester, seed: seedWallet);
      await openCard(tester, 'Kiwi');
      await tester.tap(find.text('Card details'));
      await tester.pumpAndSettle();
      expect(find.text('Alert email'), findsNothing);
    });

    testWidgets('a new card gets a typed address, and one that is not an address is refused', (tester) async {
      final ledger = await pumpAccounts(tester, bankEmails: true);
      await tapAdd(tester);
      await tester.tap(find.text('Credit card'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'YES');
      await tester.pumpAndSettle();
      await tester.tap(find.text('YES BANK').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), '4417');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Alert email, optional. Add one'), findsOneWidget);

      await openAlertEmail(tester);
      expect(find.textContaining('Where YES BANK sends its alert emails.'), findsOneWidget);
      expect(button(tester, 'Save').onTap, isNotNull, reason: 'None is picked');
      await tester.tap(find.byKey(AlertEmailSheet.otherFieldKey));
      await tester.pumpAndSettle();
      expect(button(tester, 'Save').onTap, isNull, reason: 'Another address is picked and empty');
      await tester.enterText(find.byKey(AlertEmailSheet.otherFieldKey), 'asha.k@example');
      await tester.pumpAndSettle();
      await tapText(tester, 'Save');
      expect(find.textContaining('That isn’t an email address.'), findsOneWidget);

      await tester.enterText(find.byKey(AlertEmailSheet.otherFieldKey), ' Asha.K@Example.com');
      await tester.pumpAndSettle();
      expect(find.textContaining('That isn’t an email address.'), findsNothing, reason: 'typing clears it');
      await tapText(tester, 'Save');
      expect(find.text('asha.k@example.com ›'), findsOneWidget);
      await tapText(tester, 'Add card');

      final saved = (await tester.runAsync(() => ledger.watchAccounts(AccountKind.creditCard).first))!.single;
      expect(saved.alertEmail, 'asha.k@example.com');
    });

    testWidgets('Details offer the addresses already saved, and None clears it', (tester) async {
      final ledger = await pumpAccounts(
        tester,
        bankEmails: true,
        seed: (ledger) async {
          await seedWallet(ledger);
          final kiwi = (await ledger.accounts(AccountKind.creditCard)).single;
          await ledger.saveAccountDetails(
            kiwi.id,
            nickname: kiwi.nickname,
            isDefault: kiwi.isDefault,
            billDueDay: kiwi.billDueDay,
            alertEmail: (address: 'asha.k@example.com'),
          );
        },
      );
      Future<LedgerAccount> primary() async =>
          (await tester.runAsync(() => ledger.watchAccounts(AccountKind.bank).first))!.single;

      await openCard(tester, 'Primary');
      await tester.tap(find.text('Account details'));
      await tester.pumpAndSettle();
      await openAlertEmail(tester);
      expect(find.text('On Kiwi ••4417'), findsOneWidget);
      await tapText(tester, 'asha.k@example.com');
      await tapText(tester, 'Save');
      expect(button(tester, 'Save changes').onTap, isNotNull);
      await tapText(tester, 'Save changes');
      expect((await primary()).alertEmail, 'asha.k@example.com');

      await tester.tap(find.text('Account details'));
      await tester.pumpAndSettle();
      await openAlertEmail(tester);
      expect(find.text('Also on Kiwi ••4417'), findsOneWidget);
      await tapText(tester, 'None');
      await tapText(tester, 'Save');
      await tapText(tester, 'Save changes');
      expect((await primary()).alertEmail, isNull);
    });
  });
}
