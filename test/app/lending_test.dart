import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/ledger/lending_types.dart';
import 'package:loopd/core/routing/route_paths.dart';
import 'package:loopd/features/lending/lending.dart';

import '../support/fake_share_api.dart';
import '../support/pump_loopd_app.dart';

/// Lending in the whole app, where Today, Money and the Review Inbox are
/// joined. Every name and amount is made up.
void main() {
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String primary;
  final day = DateTime.now().subtract(const Duration(days: 10));

  Future<AppDatabase> start(WidgetTester tester, {Future<void> Function(AppDatabase db)? seed, FakeShareApi? share}) =>
      pumpLoopdApp(
        tester,
        share: share,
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

  /// Every loan says what it was for (owner, 1 Jan 2027).
  Future<void> sayWhatFor(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(LendSheet.aboutKey));
    await tester.enterText(find.byKey(LendSheet.aboutKey), 'Dinner');
    await tester.pumpAndSettle();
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

  testWidgets('lend, see it everywhere, get some back, and undo', (tester) async {
    await start(tester);
    expect(find.text('Lent to friends'), findsNothing);
    await openLendingTab(tester);
    expect(find.text('Nothing owed either way'), findsOneWidget);

    await tap(tester, find.text('Lend money'));
    expect(enabled(tester, 'Save loan'), isFalse);
    await tester.enterText(find.byKey(LendSheet.amountKey), '5000');
    expect(find.text('Pick who you lent to'), findsOneWidget);
    await pickName(tester, 'Arun');
    expect(find.text('New in Dues'), findsOneWidget);
    await tester.enterText(find.byKey(LendSheet.aboutKey), 'Bike repair');
    await tester.pumpAndSettle();
    expect(find.text('Only a label. Loopd keeps no bank balance.'), findsOneWidget);
    await tap(tester, find.text('Save loan ₹5,000'));
    expect(find.text('Lent ₹5,000 to Arun'), findsOneWidget);
    expect(find.text('Owed to you'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Mark received from Arun'));
    await tester.enterText(find.byKey(LendSheet.amountKey), '5001');
    await tester.pumpAndSettle();
    expect(find.text('More than the ₹5,000 Arun owes'), findsOneWidget);
    expect(enabled(tester, 'Save repayment ₹5,001'), isFalse);
    await tester.enterText(find.byKey(LendSheet.amountKey), '1400');
    await tester.pumpAndSettle();
    expect(find.text('Arun will still owe ₹3,600'), findsOneWidget);
    await tap(tester, find.text('Savings'));
    await tap(tester, find.text('Save repayment ₹1,400'));
    expect(find.text('Lent ₹5,000 · ₹1,400 back'), findsWidgets);

    // The person's page, inside the Money tab, with the bank on each entry.
    await tap(tester, find.bySemanticsLabel(RegExp('^Arun owes you ₹3,600')));
    expect(find.byType(PersonPage), findsOneWidget);
    expect(find.byType(LoopdTabBar), findsOneWidget);
    expect(find.text('left of ₹5,000'), findsOneWidget);
    await tap(tester, find.text('Bike repair'));
    expect(find.text('₹3,600 left'), findsOneWidget);
    expect(find.text('Federal Primary ••2210'), findsOneWidget);
    await tap(tester, find.text('Came back'));
    expect(find.text('HDFC Savings ••8124'), findsOneWidget);
    expect(find.text('Federal Primary ••2210'), findsNothing, reason: 'one line is open at a time');

    // Today has the same amounts, and opens Lending.
    await tap(tester, find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Today')));
    expect(find.text('Lent to friends'), findsOneWidget);
    expect(find.text('All clear'), findsNothing);
    expect(find.bySemanticsLabel('Spending'), findsNothing, reason: 'lending is never spending');
    await tap(
      tester,
      find.descendant(of: find.byType(LentCard), matching: find.bySemanticsLabel(RegExp('^Arun owes you ₹3,600'))),
    );
    expect(find.text('Owed to you'), findsOneWidget);
    expect(await ledger.healthCheck(), isEmpty);
  });

  testWidgets('Lent to friends is below Spending on Today', (tester) async {
    await start(
      tester,
      seed: (_) async {
        await lend('Arun', 500000);
        await ledger.recordExpense(
          amountPaise: 6200,
          method: PaymentMethod.upi,
          fundingAccountId: primary,
          categoryId: 'category-food',
          occurredAt: DateTime.now(),
        );
      },
    );
    expect(find.bySemanticsLabel('Spending'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Lent to friends'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Lent to friends')).dy,
      greaterThan(tester.getTopLeft(find.bySemanticsLabel('Spending')).dy),
    );
  });

  testWidgets('Money is back on Expenses after leaving the tab', (tester) async {
    await start(tester);
    await openLendingTab(tester);
    expect(find.text('Nothing owed either way'), findsOneWidget);
    await tap(tester, find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Today')));
    await tap(tester, find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Money')));
    expect(find.text('Nothing owed either way'), findsNothing, reason: 'Expenses again');
    expect(tester.getSemantics(find.bySemanticsLabel('Expenses')).flagsCollection.isSelected.toBoolOrNull(), isTrue);
  });

  testWidgets('Undo after lending removes it', (tester) async {
    await start(tester);
    await openLendingTab(tester);
    await tap(tester, find.text('Lend money'));
    await tester.enterText(find.byKey(LendSheet.amountKey), '700');
    await pickName(tester, 'Divya');
    await tap(tester, find.text('Cash'));
    await sayWhatFor(tester);
    await tap(tester, find.text('Save loan ₹700'));
    expect((await ledger.lending()).people.single.entries.single.account?.id, SystemAccounts.cash);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing owed either way'), findsOneWidget);
  });

  testWidgets('the + sheet opens Lend money', (tester) async {
    await start(tester);
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Lent'));
    expect(find.text('Lend money'), findsOneWidget);
    expect(find.text('Pick who you lent to'), findsOneWidget);
  });

  testWidgets('a history row can be changed or deleted, and says Edited', (tester) async {
    await start(tester, seed: (_) => lend('Arun', 500000, about: 'Bike'));
    await openLendingTab(tester);
    await tap(tester, find.bySemanticsLabel(RegExp('^Arun owes you')));
    await tap(tester, find.text('Bike'));
    await tap(tester, find.bySemanticsLabel(RegExp('^Lent ₹5,000')));
    expect(find.text('Edit loan'), findsOneWidget);
    expect(find.text('A loan stays with its person'), findsOneWidget);
    await tap(tester, find.byKey(LendSheet.personKey));
    expect(find.byType(PersonPicker), findsNothing, reason: 'a loan stays with its person');
    await tester.enterText(find.byKey(LendSheet.amountKey), '4000');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Save changes'));
    expect(find.textContaining('Edited'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel(RegExp('^Lent ₹4,000')));
    await tap(tester, find.text('Delete loan'));
    expect(find.text('Nothing is recorded for this person any more.'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Arun'), findsWidgets);
  });

  testWidgets('loans with the same What for are one line, each time inside it', (tester) async {
    await start(
      tester,
      seed: (_) async {
        await lend('Arun', 600000, about: 'Rent');
        await lend('Arun', 90000, about: 'Petrol');
        await lend('Arun', 600000, about: ' rent ');
        await ledger.recordRepayment(
          personId: (await ledger.lending()).people.single.id,
          amountPaise: 600000,
          toAccountId: primary,
          occurredAt: day,
        );
      },
    );
    await openLendingTab(tester);
    await tap(tester, find.bySemanticsLabel(RegExp('^Arun owes you')));
    expect(
      find.bySemanticsLabel(RegExp(r'^rent, 2 times · last .*, ₹6,000 left of ₹12,000\. Show$', caseSensitive: false)),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'^Petrol, .*, ₹900 nothing back\. Show$')), findsOneWidget);
    await tap(tester, find.text('left of ₹12,000'));
    expect(find.text('All back'), findsOneWidget);
    expect(find.text('To come'), findsOneWidget);
    await tap(tester, find.text('left of ₹12,000'));
    expect(find.text('To come'), findsNothing);
  });

  testWidgets('a loan with a repayment says why it cannot be deleted', (tester) async {
    await start(
      tester,
      seed: (_) async {
        await lend('Arun', 500000);
        await ledger.recordRepayment(
          personId: (await ledger.lending()).people.single.id,
          amountPaise: 100000,
          toAccountId: primary,
          occurredAt: day,
        );
      },
    );
    await openLendingTab(tester);
    await tap(tester, find.bySemanticsLabel(RegExp('^Arun owes you')));
    await tap(tester, find.text('No reason saved'));
    await tap(tester, find.bySemanticsLabel(RegExp('^Lent ₹5,000')));
    await tap(tester, find.text('Delete loan'));
    expect(find.textContaining('Delete that from the list first'), findsOneWidget);
    expect((await ledger.lending()).owedPaise, 400000);
  });

  testWidgets('a repayment can pay a chosen loan', (tester) async {
    await start(
      tester,
      seed: (_) async {
        await lend('Arun', 500000, about: 'Bike');
        await lend('Arun', 600000, about: 'Rent');
      },
    );
    await openLendingTab(tester);
    await tap(tester, find.bySemanticsLabel('Mark received from Arun'));
    await tester.enterText(find.byKey(LendSheet.amountKey), '1100');
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(LendSheet.loanKey));
    await tap(tester, find.text('Rent · ₹6,000 left'));
    await tap(tester, find.text('Save repayment ₹1,100'));
    final LendingPerson(:open) = (await ledger.lending()).people.single;
    expect([for (final loan in open) (loan.entry.about, loan.leftPaise)], [('Bike', 500000), ('Rent', 490000)]);
  });

  testWidgets('a write-off asks first, stays in the history, and can be removed', (tester) async {
    await start(tester, seed: (_) => lend('Arun', 500000));
    await openLendingTab(tester);
    await tap(tester, find.bySemanticsLabel(RegExp('^Arun owes you')));
    await tap(tester, find.byKey(PersonPage.menuKey));
    await tap(tester, find.text('Write off what’s left'));
    expect(find.text('Write off ₹5,000?'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect((await ledger.lending()).owedPaise, 500000);
    await tap(tester, find.byKey(PersonPage.menuKey));
    await tap(tester, find.text('Write off what’s left'));
    await tap(tester, find.text('Write off').last);
    expect((await ledger.lending()).owedPaise, 0);
    expect(find.byKey(PersonPage.menuKey), findsNothing);
    expect(find.text('Mark received'), findsNothing);
    expect(find.text('Came back'), findsNothing, reason: 'a write-off is not money back');
    await tap(tester, find.text('Settled'));
    expect(find.text('All back'), findsNothing);
    await tap(tester, find.text('Written off').first);
    await tap(tester, find.bySemanticsLabel(RegExp('^Wrote off ₹5,000. ')));
    await tap(tester, find.text('Remove'));
    expect((await ledger.lending()).owedPaise, 500000);
  });

  testWidgets('someone who owes nothing can still be opened', (tester) async {
    await start(
      tester,
      seed: (_) async {
        await lend('Arun', 500000);
        await ledger.writeOff((await ledger.lending()).people.single.id);
      },
    );
    await openLendingTab(tester);
    expect(find.text('Nothing owed either way'), findsOneWidget);
    expect(find.text('Arun'), findsNothing);
    await tap(tester, find.bySemanticsLabel('Settled, 1. Show'));
    await tap(tester, find.bySemanticsLabel(RegExp(r'^Arun\. Nothing owed')));
    expect(find.byType(PersonPage), findsOneWidget);
  });

  testWidgets('the statement is shared only when asked, with no bank or note in it', (tester) async {
    final share = FakeShareApi();
    await start(
      tester,
      share: share,
      seed: (_) => ledger.recordLoan(
        person: 'Arun',
        amountPaise: 500000,
        fromAccountId: primary,
        occurredAt: day,
        about: 'Bike',
        note: 'private',
      ),
    );
    await openLendingTab(tester);
    await tap(tester, find.bySemanticsLabel(RegExp('^Arun owes you')));
    expect(share.shared, isEmpty);
    await tap(tester, find.text('Share a plain-text statement'));
    final text = share.shared.single;
    expect(text, contains('Arun: ₹5,000 still owed on'));
    expect(text, contains('lent ₹5,000 (Bike)'));
    for (final hidden in ['private', '2210', 'Primary', 'Federal']) {
      expect(text, isNot(contains(hidden)));
    }
  });

  testWidgets('the contact picker fills in only the name', (tester) async {
    const channel = 'dev.flutter.pigeon.loopd.ContactApi.pickName';
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMessageHandler(
      channel,
      (_) async => const StandardMessageCodec().encodeMessage(<Object?>['Meena R']),
    );
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
    await start(tester);
    await openLendingTab(tester);
    await tap(tester, find.text('Lend money'));
    await tap(tester, find.byKey(LendSheet.personKey));
    await tap(tester, find.byKey(PersonPicker.contactKey));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Meena R'), findsOneWidget);
    expect(find.text('New in Dues'), findsOneWidget);
    expect((await ledger.lending()).people, isEmpty);
  });

  group('the Review Inbox', () {
    testWidgets('money sent to a person asks, and the name from the SMS is filled in', (tester) async {
      await start(tester, seed: (db) => detect(db, 'out', InboxKind.spend, 150000, 'MEENA R'));
      await openInbox(tester);
      expect(find.text('Sent to a person · loan or expense?'), findsOneWidget);
      await tap(tester, find.text('Review'));
      expect(find.text('Money you lent is never counted as spending.'), findsOneWidget);
      await tap(tester, find.text('I lent it'));
      expect(find.text('Add to Dues'), findsOneWidget);
      expect(find.text('SMS: ₹1,500 sent to MEENA R'), findsOneWidget);
      expect(find.text('Filled in from the SMS'), findsOneWidget);
      expect(find.text('Meena R'), findsOneWidget);
      expect(find.text('From the SMS · new in Dues'), findsOneWidget);
      await sayWhatFor(tester);
      await tap(tester, find.text('Save loan ₹1,500'));
      expect(find.text('All caught up'), findsOneWidget);
      expect((await ledger.lending()).owedPaise, 150000);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await ledger.lending()).people, isEmpty);
      expect((await inbox.view()).items, hasLength(1));
    });

    // Owner, 31 Dec 2026.
    for (final (saved, picked) in [
      (['Meena Prakash'], 'Meena Prakash'),
      (['Meena Prakash', 'Meena Suresh'], 'Meena R'),
    ]) {
      testWidgets('${saved.length} saved who fit the name in the SMS: $picked is picked', (tester) async {
        await start(
          tester,
          seed: (db) async {
            for (final name in saved) {
              await lend(name, 20000);
            }
            await detect(db, 'out', InboxKind.spend, 150000, 'MEENA R');
          },
        );
        await openInbox(tester);
        await tap(tester, find.text('Review'));
        await tap(tester, find.text('I lent it'));
        expect(find.text(picked), findsOneWidget);
      });
    }

    testWidgets('It’s an expense opens the usual form, and closing the question changes nothing', (tester) async {
      await start(tester, seed: (db) => detect(db, 'out', InboxKind.spend, 150000, 'MEENA R'));
      await openInbox(tester);
      await tap(tester, find.text('Review'));
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect((await inbox.view()).items, hasLength(1));
      await tap(tester, find.text('Review'));
      await tap(tester, find.text('It’s an expense'));
      expect(find.text('Transaction details'), findsOneWidget);
      expect((await ledger.lending()).people, isEmpty);
    });

    testWidgets('with no account known, none is picked', (tester) async {
      await start(tester, seed: (db) => detect(db, 'out', InboxKind.spend, 150000, 'MEENA R', known: false));
      await openInbox(tester);
      await tap(tester, find.text('Review'));
      await tap(tester, find.text('I lent it'));
      expect(find.text('Filled in from the SMS'), findsNothing);
      expect(enabled(tester, 'Save loan ₹1,500'), isFalse);
      await tap(tester, find.text('Savings'));
      expect(enabled(tester, 'Say what it was for'), isFalse, reason: 'a loan says what it was for');
      await sayWhatFor(tester);
      expect(enabled(tester, 'Save loan ₹1,500'), isTrue);
    });

    testWidgets('money back shows once, and is saved only after Save', (tester) async {
      await start(
        tester,
        seed: (db) async {
          await lend('Karthik', 210000);
          await detect(db, 'in', InboxKind.moneyIn, 80000, 'KARTHIK');
        },
      );
      expect(find.text('₹800 from Karthik?'), findsOneWidget, reason: 'on Today');
      await openInbox(tester);
      expect(find.text('Money back?'), findsOneWidget);
      expect(find.text('From KARTHIK'), findsNothing, reason: 'not in its bank as well');
      expect(find.text('Into Primary'), findsOneWidget);
      expect(find.text('₹2,100'), findsOneWidget);
      expect(find.text('₹1,300'), findsOneWidget);
      await tap(tester, find.text('Record as repayment'));
      expect(find.text('Karthik will still owe ₹1,300'), findsOneWidget);
      expect((await ledger.lending()).owedPaise, 210000);
      await tap(tester, find.text('Save repayment ₹800'));
      expect((await ledger.lending()).owedPaise, 130000);
      expect(find.text('Money back?'), findsNothing);
    });

    testWidgets('money in that matches no one asks Is this lending?, and Yes picks who paid', (tester) async {
      await start(
        tester,
        seed: (db) async {
          await lend('Karthik', 210000);
          await lend('Arun', 50000);
          await detect(db, 'in', InboxKind.moneyIn, 125000, 'DEEPA S');
        },
      );
      await openInbox(tester);
      expect(find.text('Is this lending?'), findsOneWidget);
      expect(find.text('Money back?'), findsNothing);
      expect(find.text('Into Primary'), findsOneWidget);
      await tap(tester, find.text('Yes, money back'));
      expect(find.text('Mark received'), findsOneWidget);
      expect(find.text('Pick who paid you'), findsOneWidget);
      expect(find.text('The SMS says DEEPA S'), findsOneWidget);
      expect(enabled(tester, 'Save repayment ₹1,250'), isFalse, reason: 'nobody is picked yet');

      await tap(tester, find.byKey(LendSheet.personKey));
      expect(find.text('Who paid you?'), findsOneWidget);
      expect(find.text('Owes you ₹2,100'), findsOneWidget);
      expect(find.text('Owes you ₹500'), findsOneWidget);
      expect(find.byKey(PersonPicker.newKey), findsNothing, reason: 'money back is only from people who owe');
      await tester.enterText(find.byKey(PersonPicker.searchKey), 'kar');
      await tester.pumpAndSettle();
      expect(find.text('Arun'), findsNothing);
      await tap(tester, find.text('Karthik'));
      expect(find.text('Owes you ₹2,100 now'), findsOneWidget);
      expect(find.text('Karthik will still owe ₹850'), findsOneWidget);
      await tap(tester, find.text('Save repayment ₹1,250'));
      expect((await ledger.lending()).owedPaise, 260000 - 125000);
      expect(find.text('Is this lending?'), findsNothing);
    });

    testWidgets('Not lending dismisses money in, with Undo', (tester) async {
      await start(tester, seed: (db) => detect(db, 'in', InboxKind.moneyIn, 125000, 'DEEPA S'));
      await openInbox(tester);
      await tap(tester, find.text('Not lending'));
      expect(find.text('Is this lending?'), findsNothing);
      expect((await inbox.view()).items, isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Is this lending?'), findsOneWidget);
    });

    testWidgets('what was marked as lent can be added, or is not lent', (tester) async {
      await start(
        tester,
        seed: (db) async {
          await detect(db, 'out', InboxKind.spend, 15000, 'MEENA R');
          await inbox.markLent('out');
        },
      );
      await openInbox(tester);
      expect(find.text('Lent · not spending'), findsOneWidget);
      await tap(tester, find.text('Add to Dues'));
      expect(find.text('Meena R'), findsOneWidget);
      await pickName(tester, 'Meena');
      await sayWhatFor(tester);
      await tap(tester, find.text('Save loan ₹150'));
      expect((await ledger.lending()).people.single.name, 'Meena');
      expect(find.text('Lent · not spending'), findsNothing);
    });

    testWidgets('one dealt with meanwhile is not saved twice', (tester) async {
      await start(tester, seed: (db) => detect(db, 'out', InboxKind.spend, 150000, 'MEENA R'));
      await openInbox(tester);
      await tap(tester, find.text('Review'));
      await tap(tester, find.text('I lent it'));
      await inbox.deleteItem('out');
      await sayWhatFor(tester);
      await tap(tester, find.text('Save loan ₹1,500'));
      expect(find.text('This payment was already dealt with.'), findsOneWidget);
      expect((await ledger.lending()).people, isEmpty);
    });
  });
}
