import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/routing/route_paths.dart';
import 'package:loopd/features/lending/lending.dart';

import '../support/pump_loopd_app.dart';

/// Dues in the whole app (Phase 11, part 3, round 48): money borrowed and
/// paid back beside money lent, one amount per person. Every name and amount
/// is made up.
void main() {
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String primary;
  // At noon: an hour later is the same day, also when run late at night.
  final day = DateUtils.dateOnly(DateTime.now()).subtract(const Duration(days: 10)).add(const Duration(hours: 12));

  Future<AppDatabase> start(WidgetTester tester, {Future<void> Function(AppDatabase db)? seed}) => pumpLoopdApp(
    tester,
    seed: (db) async {
      ledger = LedgerEngine(db);
      await ledger.ensureDefaults();
      primary = await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Primary',
        bankName: 'Federal Bank',
        bankCode: 'FEDBNK',
        last4: '2210',
        makeDefault: true,
      );
      await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Savings',
        bankName: 'HDFC Bank',
        bankCode: 'HDFCBK',
        last4: '8124',
      );
      inbox = CaptureInboxEngine(db, ledger);
      await seed?.call(db);
    },
  );

  Future<void> lend(String person, int paise, {String? about}) =>
      ledger.recordLoan(person: person, amountPaise: paise, fromAccountId: primary, occurredAt: day, about: about);
  Future<void> borrow(String person, int paise, {String? about}) => ledger.recordBorrow(
    person: person,
    amountPaise: paise,
    intoAccountId: primary,
    occurredAt: day.add(const Duration(hours: 1)),
    about: about,
  );

  Future<void> detect(AppDatabase db, String id, InboxKind kind, int paise, String payee, {bool known = true}) => db
      .into(db.captureDrafts)
      .insert(
        CaptureDraftsCompanion.insert(
          id: id,
          identity: id,
          source: 'sms',
          senderCode: Value(known ? 'FEDBNK' : 'ZZZBNK'),
          body: const Value('made up'),
          receivedAt: day.millisecondsSinceEpoch,
          occurredAt: day.millisecondsSinceEpoch,
          kind: kind.db,
          amountPaise: paise,
          method: const Value('upi'),
          payee: Value(payee),
          toPerson: Value(kind == InboxKind.spend),
          accountId: Value(known ? primary : null),
          status: 'pending',
          transactionId: 'transaction-$id',
          createdAt: day.millisecondsSinceEpoch,
          updatedAt: day.millisecondsSinceEpoch,
        ),
      );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    // A list builds only what is near the screen.
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).hitTestable().first);
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Picks who was lent to in Pick a person: a name typed in, as someone new.
  Future<void> pickName(WidgetTester tester, String name) async {
    await tap(tester, find.byKey(LendSheet.personKey));
    await tester.enterText(find.byKey(PersonPicker.searchKey), name);
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(PersonPicker.newKey));
  }

  Future<void> openLendingTab(WidgetTester tester) async {
    await tap(tester, find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Money')));
    await tap(tester, find.bySemanticsLabel('Dues'));
  }

  Future<void> openInbox(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(LoopdTabBar))).push(RoutePaths.review).ignore();
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, String label) =>
      tester.getSemantics(find.bySemanticsLabel(label).last).flagsCollection.isEnabled.toBoolOrNull() ?? false;

  testWidgets('borrow, see it under You owe, and pay it back', (tester) async {
    await start(tester);
    await openLendingTab(tester);
    expect(find.text('Nothing owed either way'), findsOneWidget);

    await tap(tester, find.text('I borrowed'));
    expect(find.text('Pick who you borrowed from'), findsOneWidget);
    await tester.enterText(find.byKey(LendSheet.amountKey), '6400');
    await pickName(tester, 'Arun');
    expect(find.text('New in Dues'), findsOneWidget);
    expect(find.text('Which bank got it?'), findsOneWidget);
    await tester.enterText(find.byKey(LendSheet.aboutKey), 'Trip advance');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Save borrowing ₹6,400'));
    expect(find.text('Borrowed ₹6,400 from Arun'), findsOneWidget);
    expect(find.text('You owe'), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('^You owe ₹6,400, 1 person')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^You owe Arun ₹6,400\. Borrowed ₹6,400 on ')), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Pay back Arun'));
    expect(find.text('Pay back'), findsOneWidget);
    expect(find.text('You owe ₹6,400 now'), findsOneWidget);
    await tester.enterText(find.byKey(LendSheet.amountKey), '6401');
    await tester.pumpAndSettle();
    expect(find.text('More than the ₹6,400 you owe Arun'), findsOneWidget);
    expect(enabled(tester, 'Save payment ₹6,401'), isFalse);
    await tester.enterText(find.byKey(LendSheet.amountKey), '1200');
    await tester.pumpAndSettle();
    expect(find.text('You will still owe Arun ₹5,200'), findsOneWidget);
    expect(find.text('Which bank did it go from?'), findsOneWidget);
    await tap(tester, find.text('Save payment ₹1,200'));
    expect(find.text('Paid back ₹1,200 to Arun'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^You owe Arun ₹5,200\. Borrowed ₹6,400 · ₹1,200 paid back')), findsOneWidget);
    expect(await ledger.healthCheck(), isEmpty);
  });

  testWidgets('lent and borrowed offset into one amount, and paying it settles both', (tester) async {
    await start(
      tester,
      seed: (_) async {
        await lend('Arun', 240000, about: 'Bike repair');
        await borrow('Arun', 640000, about: 'Trip advance');
      },
    );
    await openLendingTab(tester);
    expect(find.bySemanticsLabel(RegExp(r'^You owe Arun ₹4,000\. Borrowed ₹6,400 · you lent ₹2,400')), findsOneWidget);
    expect(find.bySemanticsLabel('Mark received from Arun'), findsNothing);

    await tap(tester, find.bySemanticsLabel(RegExp('^You owe Arun')));
    expect(find.text('Borrowed ₹6,400 · you lent ₹2,400'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Bike repair, .*, ₹2,400 taken off\. Show$')), findsOneWidget);
    expect(find.text('Share a plain-text statement'), findsNothing, reason: 'no extras for money the owner owes');
    expect(find.byKey(PersonPage.menuKey), findsNothing, reason: 'a debt is never written off');
    await tap(tester, find.text('Trip advance'));
    await tap(tester, find.bySemanticsLabel(RegExp('^Borrowed ₹6,400')).last);
    expect(find.text('Edit borrowing'), findsOneWidget);
    expect(find.text('A borrowing stays with its person'), findsOneWidget);
    Navigator.of(tester.element(find.text('Edit borrowing'))).pop();
    await tester.pumpAndSettle();

    await tap(tester, find.text('Pay back'));
    await tester.enterText(find.byKey(LendSheet.amountKey), '4000');
    await tester.pumpAndSettle();
    expect(find.text('You pay it all back'), findsOneWidget);
    await tap(tester, find.text('Save payment ₹4,000'));
    expect(find.text('Nothing owed'), findsWidgets);
    expect(
      find.bySemanticsLabel(RegExp(r'^Settled, (Bike repair, Trip advance|Trip advance, Bike repair), ')),
      findsOneWidget,
    );
    final report = await ledger.lending();
    expect((report.owedPaise, report.youOwePaise), (0, 0));
  });

  testWidgets('a new loan to someone the owner owes says what is owed after it', (tester) async {
    await start(tester, seed: (_) => borrow('Arun', 640000));
    await openLendingTab(tester);
    await tap(tester, find.text('Lend money'));
    await tester.enterText(find.byKey(LendSheet.amountKey), '2400');
    await tap(tester, find.byKey(LendSheet.personKey));
    expect(find.text('You owe ₹6,400'), findsOneWidget);
    await tap(tester, find.descendant(of: find.byType(PersonPicker), matching: find.text('Arun')));
    expect(find.text('You owe ₹6,400 now'), findsOneWidget);
    expect(find.text('After this you owe Arun ₹4,000'), findsOneWidget);
  });

  group('the Review Inbox', () {
    testWidgets('money in can be money borrowed, with the name from the SMS', (tester) async {
      await start(tester, seed: (db) => detect(db, 'in', InboxKind.moneyIn, 640000, 'ARUN K'));
      await openInbox(tester);
      expect(find.text('Is this lending?'), findsOneWidget);
      await tap(tester, find.text('I borrowed it'));
      expect(find.text('I borrowed'), findsOneWidget);
      expect(find.text('Arun K'), findsOneWidget);
      expect(find.text('Filled in from the SMS'), findsOneWidget);
      await tester.ensureVisible(find.byKey(LendSheet.aboutKey));
      await tester.enterText(find.byKey(LendSheet.aboutKey), 'Trip advance');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Save borrowing ₹6,400'));
      expect(find.text('All caught up'), findsOneWidget);
      expect((await ledger.lending()).youOwePaise, 640000);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await ledger.lending()).people, isEmpty);
      expect((await inbox.view()).items, hasLength(1));
    });

    testWidgets('money sent to someone the owner owes asks Paying back first', (tester) async {
      await start(
        tester,
        seed: (db) async {
          await borrow('Arun', 640000);
          await detect(db, 'out', InboxKind.spend, 120000, 'ARUN');
        },
      );
      await openInbox(tester);
      await tap(tester, find.text('Review'));
      expect(find.text('Lent, paid back or expense?'), findsOneWidget);
      expect(find.textContaining('You owe Arun ₹6,400. Is this paying Arun back?'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Paying back')).dy,
        lessThan(tester.getTopLeft(find.text('I lent it')).dy),
        reason: 'the name fits someone owed',
      );
      await tap(tester, find.text('Paying back'));
      expect(find.text('Pay back'), findsOneWidget);
      expect(find.text('You will still owe Arun ₹5,200'), findsOneWidget);
      await tap(tester, find.text('Save payment ₹1,200'));
      expect((await ledger.lending()).youOwePaise, 520000);
      expect(find.text('All caught up'), findsOneWidget);
    });

    testWidgets('with nobody owed, money sent to a person asks only lent or expense', (tester) async {
      await start(tester, seed: (db) => detect(db, 'out', InboxKind.spend, 120000, 'MEENA R'));
      await openInbox(tester);
      await tap(tester, find.text('Review'));
      expect(find.text('Lent or expense?'), findsOneWidget);
      expect(find.text('Paying back'), findsNothing);
    });
  });
}
