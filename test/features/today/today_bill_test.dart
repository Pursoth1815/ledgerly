import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/card_bills/card_bills.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/card_bill_setting.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/today/presentation/bill_card.dart';
import 'package:loopd/features/today/today.dart';

import '../../support/find_toast.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late DateTime now;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String kiwi;
  late List<(String, DateTime, DateTime)> opened;
  late List<String> reviewed;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }
  }

  /// The card's own "payment received" SMS. The screen's own reads need the
  /// test's clock, so it moves on while the message is read.
  Future<void> cardSays(WidgetTester tester, int rupees, DateTime at) async {
    late final Future<void> read;
    await tester.runAsync(() async {
      read = inbox.ingest([
        IncomingSms(
          address: 'AX-YESBNK-S',
          body:
              'Payment of INR $rupees.00 has been received on your YES BANK Credit Card X4417 on '
              '${at.day.toString().padLeft(2, '0')}-${at.month.toString().padLeft(2, '0')}-${at.year}.',
          receivedAt: at,
        ),
      ]);
    });
    await settle(tester);
    await tester.runAsync(() => read);
  }

  Future<void> pump(
    WidgetTester tester, {
    required DateTime at,
    List<int> spends = const [11740],
    bool reduced = false,
    bool withExpenses = true,
    bool twoCards = false,
    Future<void> Function()? before,
  }) async {
    now = at;
    opened = [];
    reviewed = [];
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    ledger = LedgerEngine(database, clock: () => now);
    inbox = CaptureInboxEngine(database, ledger, clock: () => now);
    await tester.runAsync(() async {
      await ledger.ensureDefaults();
      kiwi = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Kiwi',
        bankName: 'YES BANK',
        bankCode: 'YESBNK',
        last4: '4417',
        billDueDay: 18,
      );
      if (twoCards) {
        final amber = await ledger.addAccount(
          kind: AccountKind.creditCard,
          name: 'Amber',
          bankName: 'RBL Bank',
          bankCode: 'RBLBNK',
          last4: '1200',
          billDueDay: 18,
        );
        await ledger.recordExpense(
          amountPaise: 250000,
          method: PaymentMethod.creditCard,
          fundingAccountId: amber,
          categoryId: miscCategoryId,
          occurredAt: DateTime(2026, 12, 3, 10),
          merchant: 'LAKE MESS',
        );
      }
      for (final (i, rupees) in spends.indexed) {
        await ledger.recordExpense(
          amountPaise: rupees * 100,
          method: PaymentMethod.creditCard,
          fundingAccountId: kiwi,
          categoryId: miscCategoryId,
          occurredAt: DateTime(2026, 12, 1 + i, 10),
          merchant: 'LAKE MESS',
        );
      }
    });
    await before?.call();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
          cardBillsProvider.overrideWithValue(
            CardBills(ledger, inbox, clock: () => now, paid: CardBillsPaidStore(database)),
          ),
          initialProfileNameProvider.overrideWithValue('Asha Kumar'),
        ],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
          home: TodayScreen(
            onBackUp: (_) async {},
            onReviewBillAdjustment: (context, itemId) async => reviewed.add(itemId),
            onViewBillExpenses: withExpenses
                ? (context, {required accountId, required from, required last}) async =>
                      opened.add((accountId, from, last))
                : null,
            clock: () => now,
          ),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await settle(tester);
  }

  Finder shown(String text) => find.descendant(of: find.byType(BillCard), matching: find.text(text)).hitTestable();

  testWidgets('B1: due tomorrow; tapping the card slides the sleeve down, and again folds it away', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 17, 9), spends: [11000, 740]);
    expect(find.byType(BillCard), findsOneWidget);
    expect(shown('₹11,740'), findsOneWidget);
    expect(shown('Due tomorrow'), findsOneWidget, reason: 'the badge only');
    expect(shown('18 Nov – 17 Dec'), findsOneWidget);
    expect(shown('Tap the card for details'), findsOneWidget);
    expect(shown('View expenses'), findsNothing, reason: 'the sleeve is hidden at first');

    await tester.tap(find.bySemanticsLabel(RegExp('^Kiwi bill due tomorrow, 11,740 rupees')));
    await tester.pumpAndSettle();
    expect(shown('2 expenses on Kiwi, 18 Nov to 17 Dec.'), findsOneWidget);
    expect(shown('Hide'), findsOneWidget);
    await tester.tap(shown('View expenses'));
    await tester.pumpAndSettle();
    expect(opened, [(kiwi, DateTime(2026, 11, 18), DateTime(2026, 12, 17))]);

    await tester.tap(find.byKey(BillCard.hintKey));
    await tester.pumpAndSettle();
    expect(shown('View expenses'), findsNothing);
    expect(shown('Tap the card for details'), findsOneWidget);
  });

  testWidgets('B2: due today, the badge in white, and what to pay', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 18, 9));
    expect(shown('Due today'), findsOneWidget);
    await tester.tap(find.byKey(BillCard.hintKey));
    await tester.pumpAndSettle();
    expect(shown('Pay ₹11,740 in your bank or card app.'), findsOneWidget);
  });

  testWidgets('B3: overdue, with the stamp, until a payment comes', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 20, 9));
    expect(shown('OVERDUE'), findsOneWidget);
    expect(shown('Due 18 Dec'), findsOneWidget);
    await tester.tap(find.byKey(BillCard.hintKey));
    await tester.pumpAndSettle();
    expect(shown('Overdue · 2 days'), findsOneWidget);
    expect(shown('No payment for this bill has come yet.'), findsOneWidget);

    await cardSays(tester, 11740, DateTime(2026, 12, 20, 8));
    await settle(tester);
    expect(find.byType(BillCard), findsNothing);
  });

  testWidgets('Mark as paid takes the bill away, and Undo brings it back (owner, 9 Dec 2026)', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 20, 9));
    expect(shown('OVERDUE'), findsOneWidget);
    await tester.tap(find.byKey(BillCard.hintKey));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Mark as paid')), findsOneWidget);
    await tester.tap(find.byKey(BillCard.markPaidKey));
    await settle(tester);
    expect(find.byType(BillCard), findsNothing);
    expect(find.text('Kiwi bill marked as paid'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(shown('OVERDUE'), findsOneWidget);
  });

  testWidgets('B5: paid more shows the sum and the spend; Review opens it, Looks Good saves it', (tester) async {
    await pump(
      tester,
      at: DateTime(2026, 12, 16, 20),
      before: () async {
        await cardSays(tester, 12050, DateTime(2026, 12, 16, 19));
        await tester.runAsync(() => CardBills(ledger, inbox, clock: () => now).syncAdjustments());
      },
    );
    expect(shown('Check bill'), findsOneWidget);
    expect(find.text('Kiwi card bill adjustment').hitTestable(), findsNothing, reason: 'the details are folded away');
    await tester.tap(find.byKey(BillCard.hintKey));
    await tester.pumpAndSettle();
    expect(shown('Paid ₹310 more than your expenses'), findsOneWidget);
    expect(shown('₹12,050'), findsOneWidget);
    expect(shown('Kiwi card bill adjustment'), findsOneWidget);
    expect(shown('Mark as paid'), findsNothing);
    expect(shown('View expenses'), findsNothing);

    await tester.tap(shown('Review'));
    await tester.pumpAndSettle();
    expect(reviewed, hasLength(1));

    await tester.tap(shown('Looks Good'));
    await settle(tester);
    expect(findToast('Saved ₹310 · Kiwi card bill adjustment'), findsOneWidget);
    expect(find.byType(BillCard), findsNothing);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(shown('Check bill'), findsOneWidget);
  });

  testWidgets('B4: part paid shows what was paid and what is left', (tester) async {
    await pump(
      tester,
      at: DateTime(2026, 12, 16, 9),
      spends: [1540],
      before: () => cardSays(tester, 1060, DateTime(2026, 12, 15, 19)),
    );
    expect(shown('₹480 to pay'), findsOneWidget);
    await tester.tap(find.byKey(BillCard.hintKey));
    await tester.pumpAndSettle();
    expect(shown('₹480 still to pay'), findsOneWidget);
    expect(shown('You paid less than your expenses. Due in 2 days.'), findsOneWidget);
    expect(shown('PAID'), findsOneWidget);
    expect(shown('₹1,060'), findsOneWidget);
    expect(find.byType(BillCard), findsOneWidget);
    expect(shown('on 15 Dec'), findsOneWidget);
    expect(shown('LEFT TO PAY'), findsOneWidget);
    expect(shown('by Fri, 18 Dec'), findsOneWidget);

    // Paid in full, the card goes.
    await cardSays(tester, 480, DateTime(2026, 12, 16, 8));
    await settle(tester);
    expect(find.byType(BillCard), findsNothing);
  });

  testWidgets('none 2 days before, with nothing paid', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 16, 9));
    expect(find.byType(BillCard), findsNothing);
  });

  testWidgets('with reduced motion, the sleeve opens at once', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 17, 9), reduced: true);
    await tester.tap(find.byKey(BillCard.hintKey));
    await tester.pump();
    expect(shown('View expenses'), findsOneWidget);
  });

  testWidgets('without View expenses, no bill is shown', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 17, 9), withExpenses: false);
    expect(find.byType(BillCard), findsNothing);
  });

  testWidgets('two bills on one day are one stack: a swipe sends the top one to the back', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 17, 9), twoCards: true);
    expect(find.byType(BillStack), findsOneWidget);
    expect(find.byType(BillCard), findsOneWidget, reason: 'one card on top, the other behind it');
    expect(find.bySemanticsLabel(RegExp('^Card bill 1 of 2')), findsOneWidget);
    expect(shown('₹11,740'), findsOneWidget);

    await tester.fling(find.bySemanticsLabel(RegExp('^Kiwi bill due tomorrow')), const Offset(-300, 0), 1500);
    await tester.pumpAndSettle();
    expect(shown('₹2,500'), findsOneWidget, reason: 'Amber comes forward');
    expect(find.bySemanticsLabel(RegExp('^Card bill 2 of 2')), findsOneWidget);

    // A short drag springs back.
    await tester.drag(find.bySemanticsLabel(RegExp('^Amber bill due tomorrow')), const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(shown('₹2,500'), findsOneWidget);

    await tester.fling(find.bySemanticsLabel(RegExp('^Amber bill due tomorrow')), const Offset(300, 0), 1500);
    await tester.pumpAndSettle();
    expect(shown('₹11,740'), findsOneWidget, reason: 'and round again');

    // From the middle of the card to its edge, slowly: under half its width
    // (owner, 31 Dec 2026).
    final kiwi = find.bySemanticsLabel(RegExp('^Kiwi bill due tomorrow'));
    await tester.timedDrag(kiwi, Offset(-tester.getSize(kiwi).width * 0.45, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(shown('₹2,500'), findsOneWidget);
  });
}
