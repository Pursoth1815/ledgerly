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
import 'package:loopd/design_system/components/loopd_chip.dart';
import 'package:loopd/design_system/components/loopd_throw.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/presentation/review_deck.dart';
import 'package:loopd/features/review/presentation/review_parts.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/fake_sms_api.dart';
import '../../support/find_toast.dart';
import '../../support/review_deck.dart';

/// The Review Inbox, one card at a time (29j), with By bank and By shop under
/// it. Messages, names and digits are made up.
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

  /// The payment's name on the card in front.
  String front(WidgetTester tester) => tester.widget<InboxItemCard>(find.byType(InboxItemCard)).item.payee ?? '';

  testWidgets('one card at a time, newest first, with a small one for each', (tester) async {
    final (inbox, _) = await pumpInbox(tester);
    final names = [for (final item in (await inbox.view()).items) item.payee ?? ''];
    expect(find.text('5 New'), findsOneWidget);
    expect(find.byType(InboxItemCard), findsOneWidget);
    expect(front(tester), names.first);
    for (final item in (await inbox.view()).items) {
      expect(find.byKey(ReviewDeck.miniKey('item-${item.id}')), findsOneWidget);
    }
    await tester.bringUp(3);
    expect(front(tester), names[2]);
  });

  testWidgets('the bank chips show one bank alone', (tester) async {
    await pumpInbox(tester);
    expect(find.text('All 5'), findsOneWidget);
    expect(find.text('YES 3'), findsOneWidget);
    await tester.ensureVisible(find.text('Federal 2'));
    await tester.tap(find.text('Federal 2'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('of 2\$')), findsNWidgets(2));
    await tester.tap(find.text('All 5'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('of 5\$')), findsNWidgets(5));
  });

  testWidgets('opening on one bank, as from the import summary', (tester) async {
    await pumpInbox(tester, bank: 'YESBNK');
    expect(find.bySemanticsLabel(RegExp('of 3\$')), findsNWidgets(3));
    // The unclear one first, with its reason.
    expect(find.text('Card ••9021 isn’t saved · add it?'), findsOneWidget);
  });

  /// The place of the first card [test] holds for, from 1.
  Future<int> place(CaptureInboxEngine inbox, bool Function(InboxItem item) test) async =>
      (await inbox.view()).items.indexWhere(test) + 1;

  testWidgets('a slide to the right saves a ready one, the next comes up, and Undo brings it back', (tester) async {
    final (inbox, opened) = await pumpInbox(tester);
    final at = await place(inbox, (item) => item.payee == 'malabarcorn@okaxis');
    await tester.bringUp(at);
    await tester.slideRight();
    expect((await inbox.pending()).where((i) => i.payee == 'malabarcorn@okaxis'), isEmpty);
    expect(find.textContaining('Saved ₹62'), findsOneWidget);
    expect(opened, isEmpty);
    expect(find.byType(InboxItemCard).hitTestable(), findsOneWidget, reason: 'the next one');
    expect(front(tester), isNot('malabarcorn@okaxis'));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(5));
    expect(front(tester), 'malabarcorn@okaxis', reason: 'Undo puts it in front again');
  });

  testWidgets('a short slide does nothing; a tap opens it', (tester) async {
    final (inbox, opened) = await pumpInbox(tester);
    await tester.drag(find.byType(LoopdThrow), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(5));
    await tester.tap(find.byType(InboxItemCard));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
  });

  testWidgets('one that is not spending is dismissed; an unclear one opens instead of saving', (tester) async {
    final (inbox, opened) = await pumpInbox(tester);
    await tester.bringUp(await place(inbox, (item) => item.kind == InboxKind.atm));
    await tester.tapLeft('Dismiss');
    expect((await inbox.pending()).map((i) => i.kind), isNot(contains(InboxKind.atm)));
    expect(findToast('Dismissed · not spending'), findsOneWidget);

    await tester.bringUp(await place(inbox, (item) => item.state == InboxState.needsLook));
    await tester.slideRight();
    expect(opened, hasLength(1));
    expect(await inbox.pending(), hasLength(4), reason: 'nothing is saved');
    expect(find.byType(InboxItemCard).hitTestable(), findsOneWidget, reason: 'it came back');
    await tester.tapRight('Review');
    expect(opened, hasLength(2));
  });

  testWidgets('a slide to the left deletes, with Undo', (tester) async {
    final (inbox, opened) = await pumpInbox(tester);
    await tester.bringUp(await place(inbox, (item) => item.payee == 'SHOE SHOP'));
    await tester.slideLeft();
    expect(opened, isEmpty);
    expect(find.text('Deleted from inbox'), findsOneWidget);
    expect((await inbox.pending()).where((i) => i.payee == 'SHOE SHOP'), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await inbox.pending(), hasLength(5));
  });

  testWidgets('the buttons under the card do the same, down to the last one', (tester) async {
    final (inbox, _) = await pumpInbox(tester);
    for (var left = 5; left > 0; left--) {
      await tester.tap(find.byKey(ReviewDeck.leftKey));
      await tester.pumpAndSettle();
      expect(await inbox.pending(), hasLength(left - 1));
    }
    expect(find.text('All caught up'), findsOneWidget);
  });

  testWidgets('Looks Good all saves a bank\'s ready ones, with one Undo', (tester) async {
    final (inbox, _) = await pumpInbox(tester);
    expect(find.textContaining('Looks Good all'), findsNothing, reason: 'two banks: pick one first');
    await tester.tap(find.text('YES 3'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Looks Good all 2'));
    await tester.pumpAndSettle();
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
    await tester.ensureVisible(find.text('By shop'));
    await tester.tap(find.text('By shop'));
    await tester.pumpAndSettle();
    expect(find.text('STATE TRANSPORT CO'), findsWidgets);
    expect(find.textContaining('2 payments · 13–14 Nov'), findsOneWidget);
    await tester.ensureVisible(find.text('Pick category for all 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick category for all 2'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(LoopdChip, 'Travel'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(LoopdChip, 'Travel'));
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
    await tester.ensureVisible(find.text('By shop'));
    await tester.tap(find.text('By shop'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pick category for all 2').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick category for all 2').first);
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsNothing);
    expect(find.text('Pick category for all 2'), findsNWidgets(2));

    await tester.ensureVisible(find.text('Pick category for all 2').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick category for all 2').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(LoopdChip, 'Travel'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(LoopdChip, 'Travel'));
    await tester.pumpAndSettle();
    // The shop left behind starts with its button, not the open list.
    expect(find.text('Pick category for all 2'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
  });
}
