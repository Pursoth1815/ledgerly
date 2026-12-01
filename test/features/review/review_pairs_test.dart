import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/open_review.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/design_system/components/loopd_pressable.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/review/review.dart';

/// Pairs and Not a payment (mockup `ReviewPairs.dc.html`, S7 to S10).
/// Messages, names and digits are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  IncomingSms sms(String address, String body, [int day = 14]) =>
      IncomingSms(address: address, body: body, receivedAt: DateTime(2026, 11, day, 11));
  final bill = [
    sms('AD-FEDBNK-S', 'Rs 8,450.00 debited from your A/c XX2210 via UPI to Kiwi Credit on 10-11-2026.', 10),
    sms('AX-YESBNK-S', 'Payment of INR 8,450.00 has been received on your YES BANK Credit Card X4417.', 11),
  ];
  final unsure = [
    sms('VM-FEDBNK-S', 'Rs 500.00 debited from your A/c XX2210 to VPA grocer@okaxis on 13-11-2026.', 13),
    sms('AD-HDFCBK-S', 'Rs 500.00 credited to A/c XX8124 on 14-11-26 from VPA friend@okaxis'),
  ];
  final ready = [
    sms('AX-YESBNK-S', 'INR 705.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 14-11-2026.'),
    sms('AX-YESBNK-S', 'INR 120.00 spent on YES BANK Card X4417 @UPI_CHAI KINGS 14-11-2026.'),
  ];
  IncomingSms points(int n) =>
      sms('AD-HDFCBK-S', 'Rs.$n paid in reward points credited to your HDFC Bank card XX2290 on 14-Nov-26');

  Future<CaptureInboxEngine> pump(
    WidgetTester tester,
    List<IncomingSms> messages, {
    Widget? home,
    String? name,
    bool onlySender = false,
    AddAccountAction? onAddAccount,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '8124');
    if (!onlySender) {
      await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
      await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
    }
    if (name != null) await ProfileNameStore(database).save(name);
    final inbox = CaptureInboxEngine(database, ledger);
    await inbox.ingest(messages);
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
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home:
              home ??
              ReviewInboxScreen(
                onReview: (context, id) => showExpenseSheet(context, reviewItemId: id),
                onLend: openLending,
                onAddAccount: onAddAccount,
              ),
        ),
      ),
    );
    // Before the database closes, even when the test fails part way.
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
    return inbox;
  }

  // Indian Bank's wording, which names the person and not the account. Every
  // name and number is made up.
  final toMe = sms(
    'AD-HDFCBK-S',
    'Sent Rs.150.00 from A/c *8124 on 15-11-26 to ASHA KUMAR.RRN 633400000001.Avl Bal Rs.1234.50.Not you?',
    15,
  );

  testWidgets('a card bill is one entry, dismissed with one Undo', (tester) async {
    final inbox = await pump(tester, bill);
    expect(find.text('1 New'), findsOneWidget);
    expect(find.text('Between your accounts'), findsNothing);
    expect(find.text('Card bill'), findsOneWidget);
    expect(find.text('Card bill paid'), findsOneWidget);
    expect(find.text('Primary'), findsOneWidget);
    expect(find.text('Kiwi'), findsOneWidget);
    expect(find.text('Bank and card messages match'), findsOneWidget);
    expect(find.text('By shop'), findsNothing);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('All caught up'), findsOneWidget);
    expect(find.text('Card bill · not spending'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await inbox.view()).pairs, hasLength(1));
  });

  testWidgets('only the amount matches: Review alone, and a payment stays a payment', (tester) async {
    final inbox = await pump(tester, unsure);
    expect(find.text('Self transfer?'), findsOneWidget);
    expect(find.text('Same amount, 1 day apart'), findsOneWidget);
    expect(find.text('Dismiss'), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('Sent to grocer@okaxis'), findsOneWidget);
    expect(find.text('Received from friend@okaxis'), findsOneWidget);
    await tester.tap(find.text('No, it’s a payment'));
    await tester.pumpAndSettle();
    expect(find.text('Self transfer?'), findsNothing);
    expect(find.text('2 New'), findsOneWidget);
    expect((await inbox.view()).items.firstWhere((i) => i.kind == InboxKind.spend).state, InboxState.ready);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Self transfer?'), findsOneWidget);
  });

  group('sent to your own name, in one SMS', () {
    testWidgets('it is above the banks, with the bin and Review', (tester) async {
      final inbox = await pump(tester, [toMe, ...ready], name: 'Asha');
      expect(find.text('Self transfer'), findsOneWidget);
      expect(find.text('Self transfer?'), findsOneWidget);
      expect(find.text('Savings'), findsOneWidget);
      expect(find.text('ASHA KUMAR'), findsOneWidget);
      expect(find.text('Part of your name'), findsOneWidget);
      expect(find.text('Is this you?'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Self transfer')).dy, lessThan(tester.getTopLeft(find.text('YES BANK')).dy));
      // Looks Good all takes the two payments only.
      await tester.scrollUntilVisible(find.text('Looks Good all 2'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Looks Good all 2'));
      await tester.pumpAndSettle();
      expect((await inbox.view()).pairs, hasLength(1));
    });

    testWidgets('Yes saves nothing, and has Undo', (tester) async {
      final inbox = await pump(tester, [toMe], name: 'Asha Kumar');
      expect(find.text('Matches your name'), findsOneWidget);
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Someone else can have the same name'), findsOneWidget);
      // The SMS names no bank, so it asks. Nothing is picked, Yes does
      // nothing yet, and the bank it was sent from is not offered.
      expect(find.text('Which bank?'), findsOneWidget);
      expect(find.textContaining('••2210'), findsOneWidget);
      expect(find.textContaining('••8124'), findsNothing);
      expect(find.text('Another bank'), findsNothing);
      await tester.tap(find.text('Yes, a self transfer'));
      await tester.pumpAndSettle();
      expect(await inbox.pending(), hasLength(1));
      await tester.tap(find.textContaining('••2210'));
      await tester.pumpAndSettle();
      expect(find.text('Which bank?'), findsNothing);
      await tester.tap(find.text('Yes, a self transfer'));
      await tester.pumpAndSettle();
      expect(find.text('Self transfer · not spending'), findsOneWidget);
      expect(await inbox.pending(), isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await inbox.view()).pairs, hasLength(1));
    });

    testWidgets('I lent it keeps it in the inbox, never as spending, and Not lent asks again', (tester) async {
      final inbox = await pump(tester, [toMe], name: 'Asha');
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No, I lent it'));
      await tester.pumpAndSettle();
      // The toast, and the card's heading.
      expect(find.text('Lent · not spending'), findsNWidgets(2));
      expect(find.text('Add to Lending'), findsOneWidget);
      expect(find.text('All caught up'), findsNothing);
      expect(find.text('Looks Good'), findsNothing);
      expect(find.text('Review'), findsNothing);
      final lent = (await inbox.view()).lent.single;
      await expectLater(inbox.confirm(lent.id), throwsA(isA<InboxException>()));
      await tester.tap(find.text('Not lent'));
      await tester.pumpAndSettle();
      expect(find.text('Self transfer?'), findsOneWidget);
      expect((await inbox.view()).lent, isEmpty);
    });

    testWidgets('No, a payment keeps it as a payment', (tester) async {
      final inbox = await pump(tester, [toMe], name: 'Asha');
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No, a payment'));
      await tester.pumpAndSettle();
      final view = await inbox.view();
      expect(view.pairs, isEmpty);
      expect(view.items, hasLength(1));
    });

    testWidgets('with no other bank saved, it offers to add one', (tester) async {
      final asked = <AccountKind>[];
      await pump(
        tester,
        [toMe],
        name: 'Asha',
        onlySender: true,
        onAddAccount: (context, kind) async => asked.add(kind),
      );
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Add bank'));
      await tester.pumpAndSettle();
      expect(asked, [AccountKind.bank]);
    });

    testWidgets('a long bank name never hides the last four digits', (tester) async {
      await pump(tester, [toMe], name: 'Asha', onlySender: true);
      final ledger = ProviderScope.containerOf(
        tester.element(find.byType(ReviewInboxScreen)),
        listen: false,
      ).read(ledgerEngineProvider);
      await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Family',
        bankName: 'The Very Long Cooperative Bank of Nowhere',
        last4: '5530',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      final digits = tester.renderObject<RenderParagraph>(find.text('••5530'));
      expect(digits.didExceedMaxLines, isFalse);
      final tile = tester.getRect(find.ancestor(of: find.text('••5530'), matching: find.byType(LoopdPressable)).first);
      expect(tester.getRect(find.text('••5530')).right, lessThanOrEqualTo(tile.right));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a bank added from the sheet can be picked at once', (tester) async {
      final inbox = await pump(
        tester,
        [toMe],
        name: 'Asha',
        onlySender: true,
        onAddAccount: (context, kind) async {
          final ledger = ProviderScope.containerOf(context, listen: false).read(ledgerEngineProvider);
          await ledger.addAccount(kind: kind, name: 'Salary', bankCode: 'ICICIB', last4: '5530');
        },
      );
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Add bank'));
      await tester.pumpAndSettle();
      expect(find.text('Which bank?'), findsOneWidget, reason: 'nothing is picked for the owner');
      await tester.tap(find.text('Salary'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, a self transfer'));
      await tester.pumpAndSettle();
      expect(await inbox.pending(), isEmpty);
    });

    testWidgets('the bin deletes it, and has Undo', (tester) async {
      final inbox = await pump(tester, [toMe], name: 'Asha');
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      expect(await inbox.pending(), isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await inbox.view()).pairs, hasLength(1));
    });
  });

  testWidgets('a card bill with only the bank SMS asks which card', (tester) async {
    final inbox = await pump(tester, [bill.first]);
    expect(find.text('Card bill?'), findsOneWidget);
    expect(find.text('Which card?'), findsOneWidget);
    expect(find.text('The SMS doesn’t say which card'), findsOneWidget);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('Which card did you pay?'), findsOneWidget);
    expect(find.text('No, I lent it'), findsNothing);
    // Cards only.
    expect(find.textContaining('••8124'), findsNothing);
    await tester.tap(find.text('Yes, a card bill'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(1));
    await tester.tap(find.textContaining('••4417'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, a card bill'));
    await tester.pumpAndSettle();
    expect(find.text('Card bill · not spending'), findsOneWidget);
    expect(await inbox.pending(), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await inbox.view()).pairs, hasLength(1));
  });

  testWidgets('a card added from the sheet can pair the bill, and Yes then takes both', (tester) async {
    late final CaptureInboxEngine inbox;
    inbox = await pump(
      tester,
      bill,
      onlySender: true,
      onAddAccount: (context, kind) async {
        final ledger = ProviderScope.containerOf(context, listen: false).read(ledgerEngineProvider);
        await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
        await ledger.addAccount(kind: kind, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
        // As the app does when accounts change.
        await inbox.rematch();
      },
    );
    await tester.tap(find.text('Review').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Add card'));
    await tester.pumpAndSettle();
    expect(find.text('Which card did you pay?'), findsNothing);
    await tester.tap(find.text('Yes, a card bill'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(2));
  });

  testWidgets('Looks Good all, By shop and the bank filter leave them alone', (tester) async {
    final inbox = await pump(tester, [...bill, ...unsure, ...ready]);
    expect(find.text('4 New'), findsOneWidget);
    expect(find.text('Self transfer and card bill'), findsOneWidget);
    await tester.tap(find.text('By shop'));
    await tester.pumpAndSettle();
    expect(find.text('Self transfer and card bill'), findsNothing);
    await tester.tap(find.text('By bank'));
    await tester.pumpAndSettle();
    // The banks are below them, so scroll down to the filter.
    await tester.scrollUntilVisible(find.text('YES 2'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('All 2'), findsOneWidget);
    await tester.tap(find.text('YES 2'));
    await tester.pumpAndSettle();
    expect(find.text('Self transfer and card bill'), findsNothing);
    await tester.ensureVisible(find.text('Looks Good all 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Looks Good all 2'));
    await tester.pumpAndSettle();
    expect(find.text('Saved 2 · ₹825'), findsOneWidget);
    expect((await inbox.view()).pairs, hasLength(2));
  });

  testWidgets('a payment with two possible other halves gets Review, not a green tick', (tester) async {
    await pump(tester, [
      ...unsure,
      sms('AD-HDFCBK-S', 'Rs 500.00 credited to A/c XX8124 on 14-11-26 from VPA cousin@okaxis'),
    ]);
    expect(find.text('Self transfer'), findsNothing);
    expect(find.text('A payment, or a self transfer?'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('Not a payment shows what it covers first, then ignores them all, with one Undo', (tester) async {
    final inbox = await pump(tester, [points(120), points(95), ...ready]);
    Future<void> openSheet() async {
      await tester.ensureVisible(find.text('Review').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review').first);
      await tester.pumpAndSettle();
      final ignore = find.text('Not a payment · ignore messages like this');
      await tester.scrollUntilVisible(
        ignore,
        300,
        scrollable: find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(ignore);
      await tester.pumpAndSettle();
    }

    await openSheet();
    expect(find.text('Messages like this · HDFCBK'), findsOneWidget);
    expect(find.textContaining('1 more like this is waiting'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(4), reason: 'Cancel ignores nothing');

    await tester.tap(find.text('Not a payment · ignore messages like this'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ignore these'));
    await tester.pumpAndSettle();
    expect(find.text('Ignored 2 · not payments'), findsOneWidget);
    expect(await inbox.pending(), hasLength(2));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(4));
  });

  group('on Today', () {
    final today = Scaffold(
      body: SingleChildScrollView(child: ReviewStack(onReview: (context, id) async {})),
    );
    final transfer = [
      sms('AD-HDFCBK-S', 'Rs 150.00 debited from A/c XX8124 to ASHA K. UPI Ref No 633400000001', 15),
      sms('VM-FEDBNK-S', 'Rs 150.00 credited to your A/c XX2210. UPI Ref No 633400000001', 15),
    ];

    testWidgets('a self transfer shows both banks, and nothing that could save it', (tester) async {
      final inbox = await pump(tester, [...transfer, ready.first], home: today);
      expect(find.text('2 New'), findsOneWidget);
      // The newest one is on top, even with a payment waiting.
      expect(find.text('Self transfer'), findsOneWidget);
      expect(find.text('From'), findsOneWidget);
      expect(find.text('Savings'), findsOneWidget);
      expect(find.text('To'), findsOneWidget);
      expect(find.text('Primary'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
      expect(find.text('Both accounts are yours, so this is not spending.'), findsOneWidget);
      expect(find.text('Looks Good'), findsNothing);
      expect(find.text('Category'), findsNothing);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text('Self transfer'), findsNothing);
      expect(find.text('STATE TRANSPORT CO'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await inbox.view()).pairs, hasLength(1));
    });

    testWidgets('what was lent is not on Today', (tester) async {
      final inbox = await pump(tester, [toMe], home: today, name: 'Asha');
      expect(find.text('Waiting for confirmation'), findsOneWidget);
      await inbox.markLent((await inbox.view()).pairs.single.out.id);
      await tester.pumpAndSettle();
      expect(find.text('Waiting for confirmation'), findsNothing);
    });

    testWidgets('it still shows when the money-in SMS was dismissed first', (tester) async {
      final inbox = await pump(tester, transfer, home: today);
      await inbox.dismiss((await inbox.view()).pairs.single.into!.id);
      await tester.pumpAndSettle();
      expect(find.text('Self transfer'), findsOneWidget);
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      expect(find.textContaining('· dismissed'), findsOneWidget);
      await tester.tap(find.text('No, it’s a payment'));
      await tester.pumpAndSettle();
      expect(find.text('Kept as a payment'), findsOneWidget);
      expect(find.text('Looks Good'), findsOneWidget);
    });

    testWidgets('one SMS to your own name shows your name in place of a bank', (tester) async {
      await pump(tester, [toMe], home: today, name: 'Asha');
      expect(find.text('Self transfer?'), findsOneWidget);
      expect(find.text('ASHA KUMAR'), findsOneWidget);
      expect(find.text('Part of your name'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
      expect(find.text('Looks Good'), findsNothing);
      expect(find.text('Category'), findsNothing);
    });

    testWidgets('a bank with no nickname is named once', (tester) async {
      final inbox = await pump(tester, const [], home: today);
      final context = tester.element(find.byType(ReviewStack));
      final ledger = ProviderScope.containerOf(context).read(ledgerEngineProvider);
      await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Indian Bank',
        bankName: 'Indian Bank',
        bankCode: 'INDBNK',
        last4: '6630',
      );
      await inbox.ingest([sms('AD-INDBNK-S', 'Sent Rs.90.00 from A/c *6630 on 14-11-26 to GROCER.RRN 633400000002.')]);
      await tester.pumpAndSettle();
      expect(find.text('Indian Bank'), findsOneWidget);
      expect(find.text('Bank account ••6630'), findsOneWidget);
      expect(find.textContaining('Indian Bank ·'), findsNothing);
    });

    testWidgets('an unsure one asks, with one orange Review', (tester) async {
      await pump(tester, unsure, home: today);
      expect(find.text('Self transfer?'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
      expect(find.text('Dismiss'), findsNothing);
    });

    testWidgets('the card fits a small phone with large text', (tester) async {
      await pump(tester, transfer, home: today);
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a long name fits the entry and the sheet on a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, [
      sms(
        'AD-HDFCBK-S',
        'Sent Rs.1,50,000.00 from A/c *8124 on 14-11-26 to ASHA VENKATASUBRAMANIAN KUMAR.RRN 633400000001.',
      ),
    ], name: 'Asha');
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Review'), 100, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('No, a payment').hitTestable(), findsOneWidget);
    expect(find.text('No, I lent it').hitTestable(), findsOneWidget);
  });

  testWidgets('S13 and the Lent section fit a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final inbox = await pump(tester, [bill.first, toMe], name: 'Asha');
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    final pairs = (await inbox.view()).pairs;
    await inbox.markLent(pairs.firstWhere((pair) => pair.kind == PairKind.transfer).out.id);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Not lent'), 100, scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Review'), -100, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Yes, a card bill').hitTestable(), findsOneWidget);
    expect(find.text('No, it’s a payment').hitTestable(), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the sheets fit a small phone with large text, ${brightness.name}', (tester) async {
      await pump(tester, unsure);
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Review'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Yes, a self transfer').hitTestable(), findsOneWidget);
      expect(find.text('No, it’s a payment').hitTestable(), findsOneWidget);
    });
  }
}
