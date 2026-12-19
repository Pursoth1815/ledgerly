import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/fake_sms_api.dart';
import '../../support/find_toast.dart';

/// The Review Inbox by bank (mockup `ReviewImport.dc.html`, S5). Messages,
/// names and digits are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<(CaptureInboxEngine, List<String>)> pumpInbox(WidgetTester tester, {String? bank}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
    await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    final inbox = CaptureInboxEngine(database, ledger);
    await inbox.ingest([
      for (final sms in sampleInbox())
        IncomingSms(
          address: sms.address,
          body: sms.body,
          receivedAt: DateTime.fromMillisecondsSinceEpoch(sms.receivedAt),
        ),
    ]);
    final opened = <String>[];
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
          home: ReviewInboxScreen(
            bankCode: bank,
            onReview: (context, id) async => opened.add(id),
            onLend: (context, id, {personId, received = false, borrowed = false, payBack = false}) async {},
            onReviewTicket: (context, ticket) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (inbox, opened);
  }

  testWidgets('payments are grouped by bank, with chips to filter', (tester) async {
    await pumpInbox(tester);
    expect(find.text('5 New'), findsOneWidget);
    expect(find.text('All 5'), findsOneWidget);
    expect(find.text('YES 3'), findsOneWidget);
    expect(find.text('Federal 2'), findsOneWidget);
    expect(find.text('YES BANK'), findsOneWidget);
    expect(find.text('Federal Bank'), findsOneWidget);
    // The unclear one first, with its reason and one orange Review.
    expect(find.text('Card ••9021 isn’t saved · add it?'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.text('Dismiss'), findsOneWidget);

    await tester.tap(find.text('Federal 2'));
    await tester.pumpAndSettle();
    expect(find.text('YES BANK'), findsNothing);
    expect(find.text('Federal Bank'), findsOneWidget);
  });

  testWidgets('opening on one bank, as from the import summary', (tester) async {
    await pumpInbox(tester, bank: 'YESBNK');
    expect(find.text('YES BANK'), findsOneWidget);
    expect(find.text('Federal Bank'), findsNothing);
  });

  testWidgets('Looks Good saves a ready one, and Undo brings it back', (tester) async {
    final semantics = tester.ensureSemantics();
    final (inbox, _) = await pumpInbox(tester);
    await tester.ensureVisible(find.bySemanticsLabel('Looks Good, malabarcorn@okaxis'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Looks Good, malabarcorn@okaxis'));
    await tester.pumpAndSettle();
    final pending = await inbox.pending();
    expect(pending.where((i) => i.payee == 'malabarcorn@okaxis'), isEmpty);
    expect(find.textContaining('Saved ₹62'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(5));
    semantics.dispose();
  });

  testWidgets('Dismiss a not-spending one; Review opens the unclear one', (tester) async {
    final (inbox, opened) = await pumpInbox(tester);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect((await inbox.pending()).map((i) => i.kind), isNot(contains(InboxKind.atm)));
    expect(findToast('Dismissed · not spending'), findsOneWidget);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
  });

  testWidgets('an unclear one can be deleted from its row, with Undo', (tester) async {
    final semantics = tester.ensureSemantics();
    final (inbox, opened) = await pumpInbox(tester);
    await tester.tap(find.bySemanticsLabel('Delete SHOE SHOP from the inbox'));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    expect(find.text('Deleted from inbox'), findsOneWidget);
    expect((await inbox.pending()).where((i) => i.payee == 'SHOE SHOP'), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(5));
    semantics.dispose();
  });

  testWidgets('Looks Good all saves a bank\'s ready ones, with one Undo', (tester) async {
    final (inbox, _) = await pumpInbox(tester);
    // YES BANK has two ready ones; Federal Bank has one, so no button there.
    expect(find.text('Looks Good all 2'), findsOneWidget);
    expect(find.textContaining('Looks Good all'), findsOneWidget);
    await tester.tap(find.text('Looks Good all 2'));
    await tester.pumpAndSettle();
    expect(findToast('Saved 2 · ₹1,005'), findsOneWidget);
    // The unclear one stays.
    expect(await inbox.pending(), hasLength(3));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(5));
  });

  testWidgets('By shop: one pick saves every payment of that shop in the category', (tester) async {
    final (inbox, _) = await pumpInbox(tester);
    await inbox.ingest([
      IncomingSms(
        address: 'AX-YESBNK-S',
        body: 'INR 120.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 13-11-2026 08:00:00 am.',
        receivedAt: DateTime(2026, 11, 13, 8, 1),
      ),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('By shop'));
    await tester.pumpAndSettle();
    expect(find.text('STATE TRANSPORT CO'), findsOneWidget);
    expect(find.textContaining('2 payments · 13–14 Nov'), findsOneWidget);
    await tester.tap(find.text('Pick category for all 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Travel'));
    await tester.pumpAndSettle();
    expect(findToast('Saved 2 · Travel · ₹825'), findsOneWidget);
    expect((await inbox.pending()).where((i) => i.payee == 'STATE TRANSPORT CO'), isEmpty);
    expect(find.text('No shop has more than one payment waiting.'), findsOneWidget);
  });

  testWidgets('By shop: Cancel closes the categories, and the next shop starts closed', (tester) async {
    final (inbox, _) = await pumpInbox(tester);
    await inbox.ingest([
      for (final (shop, day) in [('STATE TRANSPORT CO', 13), ('CHAI KINGS', 12), ('CHAI KINGS', 11)])
        IncomingSms(
          address: 'AX-YESBNK-S',
          body: 'INR 120.00 spent on YES BANK Card X4417 @UPI_$shop $day-11-2026 08:00:00 am.',
          receivedAt: DateTime(2026, 11, day, 8, 1),
        ),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('By shop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick category for all 2').first);
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsNothing);
    expect(find.text('Pick category for all 2'), findsNWidgets(2));

    await tester.tap(find.text('Pick category for all 2').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Travel'));
    await tester.pumpAndSettle();
    // The shop left behind starts with its button, not the open list.
    expect(find.text('Pick category for all 2'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
  });
}
