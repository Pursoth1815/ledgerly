import 'dart:async';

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
import 'package:loopd/features/expenses/expenses.dart';

import '../support/pump_loopd_app.dart';

/// Split a bill in the whole app (Phase 11, part 4, round 49): the owner's
/// share is spending and each friend's share goes to Dues. Every name and
/// amount is made up.
void main() {
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String primary;
  // Today's start: passed whatever the time is, and always in this month.
  final day = DateUtils.dateOnly(DateTime.now());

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
      inbox = CaptureInboxEngine(db, ledger);
      await seed?.call(db);
    },
  );

  Future<String> split(int paise, Map<String, int> friends) => ledger.recordSplit(
    billPaise: paise,
    method: PaymentMethod.upi,
    fundingAccountId: primary,
    categoryId: 'category-food',
    occurredAt: day,
    merchant: 'Saravana Bhavan',
    shares: [
      for (final MapEntry(key: person, value: amount) in friends.entries)
        BillShare(person: person, amountPaise: amount),
    ],
  );

  Future<String> personId(String name) async => (await ledger.lending()).people.firstWhere((p) => p.name == name).id;

  /// A list builds only what is near the screen: from the top of the form
  /// (or the page), it scrolls down to [finder].
  Future<void> reach(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isNotEmpty) return;
    final form = find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable));
    final scrollable = form.evaluate().isNotEmpty ? form.first : find.byType(Scrollable).hitTestable().last;
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pump();
    if (finder.evaluate().isEmpty) await tester.scrollUntilVisible(finder, 200, scrollable: scrollable);
  }

  Future<void> type(WidgetTester tester, Finder field, String text) async {
    await reach(tester, field);
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await reach(tester, finder);
    await tester.ensureVisible(finder.last);
    await tester.pumpAndSettle();
    await tester.tap(finder.last);
    await tester.pumpAndSettle();
  }

  Future<void> addFriend(WidgetTester tester, String name) async {
    await tap(tester, find.byKey(SplitSheet.addKey));
    await tester.enterText(find.byKey(SplitSheet.nameKey), name);
    await tester.pumpAndSettle();
    await tap(tester, find.text('+ Add $name'));
  }

  Future<void> openPerson(WidgetTester tester, String name) async {
    await tap(tester, find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Money')));
    await tap(tester, find.bySemanticsLabel('Dues'));
    await tap(tester, find.bySemanticsLabel(RegExp('^$name owes you')));
  }

  bool enabled(WidgetTester tester, String label) =>
      tester.getSemantics(find.bySemanticsLabel(label).last).flagsCollection.isEnabled.toBoolOrNull() ?? false;

  testWidgets('split a new bill equally: your share is spending, the rest goes to Dues', (tester) async {
    await start(tester);
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('New Expense'));
    await tester.pumpAndSettle();

    await tap(tester, find.byKey(ExpenseSheet.splitKey));
    expect(find.text('Type the amount first'), findsOneWidget);
    await type(tester, find.byKey(ExpenseSheet.amountFieldKey), '2100');
    expect(find.text('Split this bill?'), findsOneWidget);
    await tap(tester, find.byKey(ExpenseSheet.splitKey));
    expect(find.text('Split ₹2,100'), findsOneWidget);
    await addFriend(tester, 'Arun');
    await addFriend(tester, 'Divya');
    expect(find.text('Shared by 3'), findsOneWidget);
    expect(find.text('Will owe you ₹700'), findsNWidgets(2));
    await tap(tester, find.byKey(SplitSheet.useKey));

    expect(find.text('Split with Arun and Divya'), findsOneWidget);
    expect(find.text('₹700 each · equally'), findsOneWidget);
    expect(find.text('Your share ₹700 · ₹1,400 to Dues'), findsOneWidget);
    expect(find.text('Lent this to someone?'), findsNothing, reason: 'a split bill is not lent whole');
    await tap(tester, find.text('Food'));
    await tap(tester, find.text('Save ₹2,100'));
    expect(find.text('Saved ₹2,100'), findsOneWidget);
    expect(find.text('Food · split with 2'), findsOneWidget);

    final now = DateTime.now();
    final report = await ledger.spending(DateTime(now.year, now.month), DateTime(now.year, now.month + 1));
    expect(report.totalPaise, 70000, reason: 'only the owner’s share (owner, 31 Dec 2026)');
    expect((await ledger.lending()).owedPaise, 2 * 70000);
    expect(await ledger.healthCheck(), isEmpty);

    await tap(tester, find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Money')));
    await reach(tester, find.text('Split · ₹1,400 owed'));
    expect(find.text('Split · ₹1,400 owed'), findsOneWidget);
  });

  testWidgets('a share in Dues opens its split; who paid back can’t go lower', (tester) async {
    late String bill;
    await start(
      tester,
      seed: (_) async {
        bill = await split(360000, {'Arun': 120000, 'Divya': 120000});
        await ledger.recordRepayment(
          personId: await personId('Arun'),
          amountPaise: 30000,
          toAccountId: primary,
          occurredAt: day,
        );
      },
    );
    await openPerson(tester, 'Arun');
    await tap(tester, find.text('Saravana Bhavan'));
    expect(find.bySemanticsLabel(RegExp(r'^Lent ₹1,200\. Saravana Bhavan · Split · ')), findsOneWidget);
    await tap(tester, find.bySemanticsLabel(RegExp(r'^Lent ₹1,200\.')));
    expect(find.text('Edit expense'), findsOneWidget, reason: 'a share is changed in its split');
    expect(find.text('Split with Arun and Divya'), findsOneWidget);

    await tap(tester, find.text('Delete expense'));
    expect(find.text('Someone in the split has paid you back. Delete that in Dues first.'), findsOneWidget);
    expect(await ledger.getExpense(bill), isNotNull);

    // Equal shares follow the bill, but never below what was paid back: at
    // ₹700, Arun keeps ₹300 and Divya gets ₹233, so it is not "each".
    await type(tester, find.byKey(ExpenseSheet.amountFieldKey), '700');
    expect(find.text('Shares changed · ₹533 to Dues'), findsOneWidget);
    expect(find.textContaining('each · equally'), findsNothing);
    await type(tester, find.byKey(ExpenseSheet.amountFieldKey), '3600');
    expect(find.text('₹1,200 each · equally'), findsOneWidget);

    await tap(tester, find.byKey(ExpenseSheet.splitKey));
    expect(find.text('Edit split'), findsOneWidget);
    expect(find.text('Paid you back ₹300 · can’t go lower'), findsOneWidget);
    await tester.enterText(find.byKey(SplitSheet.amountKey('Arun')), '200');
    await tester.pumpAndSettle();
    expect(find.text('Arun paid back ₹300, so their share can’t be less.'), findsOneWidget);
    expect(enabled(tester, 'Use this split'), isFalse);
    await tester.enterText(find.byKey(SplitSheet.amountKey('Arun')), '1300');
    await tester.pumpAndSettle();
    expect(find.text('You changed Arun’s share'), findsOneWidget);
    await tap(tester, find.byKey(SplitSheet.useKey));
    expect(find.text('Shares changed · ₹2,500 to Dues'), findsOneWidget);
    await tap(tester, find.text('Save ₹3,600'));

    final saved = (await ledger.getExpense(bill))!;
    expect(saved.amountPaise, 110000);
    expect(
      [for (final s in saved.shares) (s.person, s.amountPaise, s.paidBackPaise)],
      [('Arun', 130000, 30000), ('Divya', 120000, 0)],
    );
    expect(await ledger.healthCheck(), isEmpty);
  });

  testWidgets('only the owner’s share of a split bill is spending; a card’s bill counts it whole', (tester) async {
    late String kiwi;
    await start(
      tester,
      seed: (_) async {
        kiwi = await ledger.addAccount(
          kind: AccountKind.creditCard,
          name: 'Kiwi',
          bankName: 'YES BANK',
          last4: '4417',
          makeDefault: true,
        );
        await ledger.recordSplit(
          billPaise: 360000,
          method: PaymentMethod.creditCard,
          fundingAccountId: kiwi,
          categoryId: 'category-food',
          occurredAt: day,
          merchant: 'Saravana Bhavan',
          shares: const [
            BillShare(person: 'Arun', amountPaise: 130000),
            BillShare(person: 'Divya', amountPaise: 120000),
          ],
        );
      },
    );
    // Money: only the owner's ₹1,100 was spent on Kiwi.
    await tap(tester, find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Money')));
    await tap(tester, find.text('Kiwi'));
    expect(find.textContaining('Spent in '), findsOneWidget);
    expect(find.text('₹1,100'), findsWidgets);
    expect(find.text('₹3,600'), findsNothing);
    expect(find.text('Split · ₹2,500 owed'), findsWidgets);
    Navigator.of(tester.element(find.textContaining('Spent in '))).pop();
    await tester.pumpAndSettle();

    // Arun pays ₹1,100 back: only what is owed changes.
    await ledger.recordRepayment(
      personId: await personId('Arun'),
      amountPaise: 110000,
      toAccountId: primary,
      occurredAt: day,
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Kiwi'));
    expect(find.text('₹1,100'), findsWidgets);
    expect(find.text('Split · ₹1,400 owed'), findsWidgets);
    Navigator.of(tester.element(find.textContaining('Spent in '))).pop();
    await tester.pumpAndSettle();

    // The card's bill, as Today's View expenses opens it: the whole bill.
    unawaited(showBillExpensesSheet(tester.element(find.byType(LoopdTabBar)), accountId: kiwi, from: day, last: day));
    await tester.pumpAndSettle();
    expect(find.text('On this bill'), findsOneWidget);
    expect(find.text('₹3,600'), findsNWidgets(3), reason: 'its total, its day and its row all add up');
  });

  testWidgets('a detected payment is split in the Review Inbox, and Undo puts it back', (tester) async {
    await start(
      tester,
      seed: (db) => db
          .into(db.captureDrafts)
          .insert(
            CaptureDraftsCompanion.insert(
              id: 'out',
              identity: 'out',
              source: 'sms',
              senderCode: const Value('FEDBNK'),
              body: const Value('made up'),
              receivedAt: day.millisecondsSinceEpoch,
              occurredAt: day.millisecondsSinceEpoch,
              kind: InboxKind.spend.db,
              amountPaise: 360000,
              method: const Value('upi'),
              payee: const Value('SARAVANA BHAVAN'),
              accountId: Value(primary),
              status: 'pending',
              transactionId: 'transaction-out',
              createdAt: day.millisecondsSinceEpoch,
              updatedAt: day.millisecondsSinceEpoch,
            ),
          ),
    );
    GoRouter.of(tester.element(find.byType(LoopdTabBar))).push(RoutePaths.review).ignore();
    await tester.pumpAndSettle();
    await tap(tester, find.text('SARAVANA BHAVAN'));
    await tap(tester, find.byKey(ExpenseSheet.splitKey));
    expect(find.text('Split ₹3,600'), findsOneWidget);
    await addFriend(tester, 'Arun');
    await addFriend(tester, 'Divya');
    await tap(tester, find.byKey(SplitSheet.useKey));
    expect(find.text('₹1,200 each · equally'), findsOneWidget);
    await tap(tester, find.text('Food'));
    await tap(tester, find.text('Save ₹3,600'));
    expect(find.text('All caught up'), findsOneWidget);
    expect((await ledger.lending()).owedPaise, 240000);
    expect((await inbox.view()).items, isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await ledger.lending()).people.where((p) => p.owedPaise > 0), isEmpty);
    expect((await inbox.view()).items, hasLength(1));
    expect(await ledger.healthCheck(), isEmpty);
  });
}
