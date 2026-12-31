@Tags(['golden'])
library;

import 'package:drift/drift.dart' show DatabaseConnection, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/open_review.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/lending/lending.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for Dues (mockups L1 to L8, 5, DU1 to DU5 and Today's card), in both
/// themes (Mac only), and on a small phone with large text. Everything is
/// made up, as in the mockups.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 10);

  late LedgerEngine ledger;
  late String savings;
  late String primary;

  Future<void> detect(AppDatabase db, String id, InboxKind kind, int paise, String payee, String account, DateTime at) {
    final ms = at.millisecondsSinceEpoch;
    return db
        .into(db.captureDrafts)
        .insert(
          CaptureDraftsCompanion.insert(
            id: id,
            identity: id,
            source: 'sms',
            senderCode: Value(account == primary ? 'FEDBNK' : 'HDFCBK'),
            receivedAt: ms,
            occurredAt: ms,
            kind: kind.db,
            amountPaise: paise,
            method: const Value('upi'),
            payee: Value(payee),
            toPerson: Value(kind == InboxKind.spend),
            accountId: Value(account),
            status: 'pending',
            transactionId: 'transaction-$id',
            createdAt: ms,
            updatedAt: ms,
          ),
        );
  }

  Future<void> pump(
    WidgetTester tester,
    Widget Function() home, {
    Brightness brightness = Brightness.dark,
    bool empty = false,
    bool long = false,
    bool crowd = false,
    bool dues = false,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    ledger = LedgerEngine(database, clock: () => now);
    final inbox = CaptureInboxEngine(database, ledger, clock: () => now);
    await ledger.ensureDefaults();
    Future<String> bank(String name, String bankName, String code, String last4, {bool main = false}) =>
        ledger.addAccount(
          kind: AccountKind.bank,
          name: name,
          bankName: bankName,
          bankCode: code,
          last4: last4,
          makeDefault: main,
        );
    primary = await bank('Primary', 'Federal Bank', 'FEDBNK', '2210', main: true);
    savings = await bank('Savings', 'HDFC Bank', 'HDFCBK', '8124');
    final salary = await bank('Salary', 'ICICI Bank', 'ICICIT', '5530');
    if (dues) {
      // Round 48's people: Arun was lent ₹2,400 and lent the owner ₹6,400.
      Future<String> lend(String person, int paise, DateTime at, [String? about]) =>
          ledger.recordLoan(person: person, amountPaise: paise, fromAccountId: savings, occurredAt: at, about: about);
      Future<String> borrow(String person, int paise, DateTime at, [String? about]) =>
          ledger.recordBorrow(person: person, amountPaise: paise, intoAccountId: savings, occurredAt: at, about: about);
      await lend('Arun', 240000, DateTime(2026, 9, 10), 'Bike repair');
      await borrow('Arun', 640000, DateTime(2026, 11, 5), 'Trip advance');
      await lend('Karthik', 210000, DateTime(2026, 10, 2));
      await lend('Divya', 70000, DateTime(2026, 11, 5));
      await borrow('Meena', 220000, DateTime(2026, 10, 20));
      await ledger.recordPayBack(
        personId: (await ledger.lending()).people.singleWhere((person) => person.name == 'Meena').id,
        amountPaise: 110000,
        fromAccountId: primary,
        occurredAt: DateTime(2026, 11, 1),
      );
      await detect(database, 'payout', InboxKind.spend, 120000, 'ARUN', primary, DateTime(2026, 11, 14, 18, 40));
    } else if (!empty) {
      Future<String> lend(String person, int paise, String from, DateTime at, [String? about]) =>
          ledger.recordLoan(person: person, amountPaise: paise, fromAccountId: from, occurredAt: at, about: about);
      final arun = long ? 'Venkatanarasimharajuvaripeta Subramaniam' : 'Arun';
      final times = long ? 1100 : 1;
      await lend(arun, 500000 * times, savings, DateTime(2026, 9, 10), 'Bike repair');
      await lend(arun, 600000 * times, salary, DateTime(2026, 10, 2), 'Rent help');
      await lend('Karthik', 210000, primary, DateTime(2026, 10, 2));
      await lend('Divya', 70000, SystemAccounts.cash, DateTime(2026, 11, 5));
      await ledger.recordRepayment(
        personId: (await ledger.lending()).people.first.id,
        amountPaise: 140000,
        toAccountId: savings,
        occurredAt: DateTime(2026, 10, 15),
      );
      await detect(database, 'in', InboxKind.moneyIn, 80000, 'KARTHIK', savings, DateTime(2026, 11, 13, 17, 20));
      final deepa = long ? 'DEEPALAKSHMI VENKATARAMANAN SUNDARAM' : 'DEEPA S';
      await detect(database, 'ask', InboxKind.moneyIn, 125000, deepa, savings, DateTime(2026, 11, 14, 21, 10));
      final name = long ? 'VENKATANARASIMHARAJUVARIPETA SUBRAMANIAM' : 'MEENA R';
      await detect(database, 'out', InboxKind.spend, 150000 * times, name, primary, DateTime(2026, 11, 14, 18, 40));
      await detect(
        database,
        'lent',
        InboxKind.spend,
        15000 * times,
        'ASHA KUMAR',
        savings,
        DateTime(2026, 11, 14, 18, 30),
      );
      await inbox.markLent('lent');
      // Made-up friends, so Today's card has more than it lists.
      if (crowd) {
        for (final (i, friend) in ['Bala', 'Ravi', 'Sita', 'Gopi'].indexed) {
          await lend(friend, 50000 + i * 25000, primary, DateTime(2026, 11, 1 + i));
        }
      }
    }
    if (long) {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    } else {
      tester.view.physicalSize = const Size(1100, 2340);
      tester.view.devicePixelRatio = 2.75;
    }
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: home()),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
  }

  Widget money() => MoneyScreen(
    onOpenAccounts: (_) async {},
    lending: LendingView(clock: () => now),
    clock: () => now,
  );
  Widget inbox() =>
      const ReviewInboxScreen(onReview: openReviewItem, onLend: openLending, onReviewTicket: openTicketReview);
  Widget card() => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: LentCard(onOpen: (_) {}, clock: () => now),
        ),
      ),
    ),
  );
  Widget blank() => const Scaffold();
  BuildContext page(WidgetTester tester) => tester.element(find.byType(Scaffold).first);

  Future<void> showLending(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Dues'));
    await tester.pumpAndSettle();
  }

  Future<void> showPerson(WidgetTester tester) async {
    final person = (await ledger.lending()).people.first;
    Navigator.of(page(tester))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => PersonPage(personId: person.id, clock: () => now),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> showSheet(WidgetTester tester, Future<void> Function(BuildContext context) open) async {
    open(page(tester)).ignore();
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final name = brightness.name;
    Future<void> matches(String screen) =>
        expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${screen}_$name.png'));

    testWidgets('L1, $name', (tester) async {
      await pump(tester, money, brightness: brightness);
      await showLending(tester);
      await matches('lending');
    });

    testWidgets('L1 with nobody owing, $name', (tester) async {
      await pump(tester, money, brightness: brightness, empty: true);
      await showLending(tester);
      await matches('lending_empty');
    });

    testWidgets('5, a person, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      await showPerson(tester);
      await matches('lending_person');
      await tester.tap(find.text('Bike repair'));
      await tester.pumpAndSettle();
      await matches('lending_person_open');
    });

    testWidgets('L2, Lend money, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      await showSheet(tester, (context) => showLendSheet(context, clock: () => now));
      await matches('lending_lend');
    });

    testWidgets('L3, Mark received, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      final karthik = (await ledger.lending()).people.singleWhere((person) => person.name == 'Karthik');
      await showSheet(
        tester,
        (context) =>
            showLendSheet(context, mode: LendMode.received, personId: karthik.id, itemId: 'in', clock: () => now),
      );
      await matches('lending_received');
    });

    testWidgets('L2b, Edit loan, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      final arun = (await ledger.lending()).people.first;
      await showSheet(
        tester,
        (context) => showLendSheet(
          context,
          entry: arun.entries.firstWhere((entry) => entry.kind == TransactionKind.loan),
          clock: () => now,
        ),
      );
      await matches('lending_edit');
    });

    testWidgets('L3b, money back from someone to pick, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      await showSheet(
        tester,
        (context) => showLendSheet(context, mode: LendMode.received, itemId: 'ask', clock: () => now),
      );
      await matches('lending_received_pick');
      await tester.tap(find.byKey(LendSheet.personKey));
      await tester.pumpAndSettle();
      await matches('lending_picker');
    });

    testWidgets('L8b, Pick a person for a loan, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      await showSheet(tester, (context) => showLendSheet(context, itemId: 'out', clock: () => now));
      await tester.tap(find.byKey(LendSheet.personKey));
      await tester.pumpAndSettle();
      await matches('lending_picker_lend');
    });

    testWidgets('L4, the Review Inbox, $name', (tester) async {
      await pump(tester, inbox, brightness: brightness);
      await matches('lending_inbox');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2100));
      await tester.pumpAndSettle();
      await matches('lending_inbox_end');
    });

    testWidgets('L5, Lent or expense?, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      await showSheet(tester, (context) => openReviewItem(context, 'out'));
      await matches('lending_ask');
    });

    testWidgets('L6, Add to Lending, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      await showSheet(tester, (context) => showLendSheet(context, itemId: 'out', clock: () => now));
      await matches('lending_add');
    });

    testWidgets('L7, Write off, $name', (tester) async {
      await pump(tester, blank, brightness: brightness);
      final arun = (await ledger.lending()).people.first;
      await showSheet(tester, (context) => showWriteOffSheet(context, arun));
      await matches('lending_write_off');
    });

    testWidgets('DU1, Dues, $name', (tester) async {
      await pump(tester, money, brightness: brightness, dues: true);
      await showLending(tester);
      await matches('dues');
    });

    testWidgets('DU2, lent and borrowed, $name', (tester) async {
      await pump(tester, blank, brightness: brightness, dues: true);
      await showPerson(tester);
      await matches('dues_person');
    });

    testWidgets('DU3, I borrowed, $name', (tester) async {
      await pump(tester, blank, brightness: brightness, dues: true);
      final arun = (await ledger.lending()).people.first;
      await showSheet(
        tester,
        (context) => showLendSheet(context, mode: LendMode.borrow, personId: arun.id, clock: () => now),
      );
      await tester.enterText(find.byKey(LendSheet.amountKey), '1200');
      await tester.pumpAndSettle();
      await matches('dues_borrow');
    });

    testWidgets('DU4, Pay back, $name', (tester) async {
      await pump(tester, blank, brightness: brightness, dues: true);
      final arun = (await ledger.lending()).people.first;
      await showSheet(
        tester,
        (context) =>
            showLendSheet(context, mode: LendMode.payBack, personId: arun.id, itemId: 'payout', clock: () => now),
      );
      await matches('dues_pay_back');
    });

    testWidgets('DU5, Paying back?, $name', (tester) async {
      await pump(tester, blank, brightness: brightness, dues: true);
      await showSheet(tester, (context) => openReviewItem(context, 'payout'));
      await matches('dues_ask');
    });

    testWidgets('Today, Lent to friends, $name', (tester) async {
      await pump(tester, card, brightness: brightness);
      await matches('lending_today');
    });

    testWidgets('Today, Lent to friends, more friends than it lists, $name', (tester) async {
      await pump(tester, card, brightness: brightness, crowd: true);
      final people = (await ledger.lending()).owing.length;
      final more = people - LentCard.listed;
      expect(more, greaterThan(1));
      expect(
        find.bySemanticsLabel(RegExp('^$more more friends owe you ₹[\\d,]+\\. See all in Dues\$')),
        findsOneWidget,
      );
      expect(find.text('$more more'), findsNothing, reason: 'owner, 7 Dec 2026');
      await matches('lending_today_more');
    });
  }

  group('a small phone, large text, long names and large amounts', () {
    Future<void> scrollThrough(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, -300), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    }

    testWidgets('Lending', (tester) async {
      await pump(
        tester,
        () => Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [LendingView(clock: () => now)],
          ),
        ),
        long: true,
      );
      await scrollThrough(tester);
    });
    testWidgets('a person', (tester) async {
      await pump(tester, blank, long: true);
      await showPerson(tester);
      await tester.tap(find.bySemanticsLabel(RegExp(r'\. Show$')).first);
      await tester.pumpAndSettle();
      await scrollThrough(tester);
    });
    testWidgets('the Review Inbox', (tester) async {
      await pump(tester, inbox, long: true);
      await scrollThrough(tester);
    });
    testWidgets('Today', (tester) async {
      await pump(tester, card, long: true);
      await scrollThrough(tester);
    });
    testWidgets('the sheets', (tester) async {
      await pump(tester, blank, long: true);
      final people = (await ledger.lending()).people;
      for (final open in <Future<void> Function(BuildContext)>[
        (context) => showLendSheet(context, itemId: 'out', clock: () => now),
        (context) => showLendSheet(context, mode: LendMode.received, personId: people.first.id, clock: () => now),
        (context) => showLendSheet(context, entry: people.first.entries.first, clock: () => now),
        (context) => showLendSheet(context, mode: LendMode.received, itemId: 'ask', clock: () => now),
        (context) => openReviewItem(context, 'out'),
        (context) => showWriteOffSheet(context, people.first),
      ]) {
        await showSheet(tester, open);
        expect(tester.takeException(), isNull);
        Navigator.of(page(tester), rootNavigator: true).pop();
        await tester.pumpAndSettle();
      }
    });
    testWidgets('Pick a person', (tester) async {
      await pump(tester, blank, long: true);
      for (final mode in LendMode.values) {
        await showSheet(
          tester,
          (context) =>
              showLendSheet(context, mode: mode, itemId: mode == LendMode.lend ? 'out' : 'ask', clock: () => now),
        );
        await tester.tap(find.byKey(LendSheet.personKey));
        await tester.pumpAndSettle();
        expect(find.byType(PersonPicker), findsOneWidget);
        await scrollThrough(tester);
        Navigator.of(page(tester), rootNavigator: true)
          ..pop()
          ..pop();
        await tester.pumpAndSettle();
      }
    });
  });
}
