import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/open_review.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/ticket_inbox.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';
import 'package:loopd/features/tickets/tickets.dart';

import '../../support/fake_ticket_files.dart';
import '../../support/review_deck.dart';

/// Ticket SMS in the Review Inbox (mockup T4) and "Check this ticket" (T5).
/// Every message, number and code is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 14, 20, 5);

  IncomingSms sms(String address, String body) => IncomingSms(address: address, body: body, receivedAt: now);

  final train = sms(
    'VM-IRSMSA-S',
    'PNR-4300000003\nTrn:12653\nDt:19-11-26 Dep.Time-23:30 Hrs.\nFrm MS to TPJ\nCls:SL\nP1-S7,80\nChart Not Prepared',
  );
  final bus = sms(
    'AX-SETCTN-S',
    '* TNSTC * PNR:T00000005, DOJ:21/11/2026, Conductor Mobile No: 9000000015, Vehicle No:TN00AA0005, '
        'Route No:700A,Platform No:3.',
  );

  late TravelEngine travel;
  late TicketInbox tickets;

  Future<void> pump(WidgetTester tester, List<IncomingSms> messages, {Widget? home}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    travel = TravelEngine(database, clock: () => now);
    tickets = TicketInbox(database, travel, clock: () => now);
    await tickets.ingest(messages);
    tester.view.physicalSize = const Size(1100, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(CaptureInboxEngine(database, ledger)),
          travelEngineProvider.overrideWithValue(travel),
          ticketInboxProvider.overrideWithValue(tickets),
          ticketFilesProvider.overrideWithValue(FakeTicketFiles()),
        ],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home:
              home ??
              ReviewInboxScreen(
                onReview: openReviewItem,
                onLend: openLending,
                onReviewTicket: (context, draft) => showTicketReview(context, draft, clock: () => now),
                clock: () => now,
              ),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('a ticket SMS waits as a card', (tester) async {
    await pump(tester, [train]);
    expect(find.text('1 New'), findsOneWidget);
    expect(find.text('MS → TPJ'), findsOneWidget);
    expect(find.textContaining('Train 12653 · railway SMS'), findsOneWidget);
    expect(find.textContaining('· 23:30'), findsOneWidget);
    expect(find.text('S7 / 80 · SL'), findsOneWidget);
  });

  testWidgets('a tap opens Check this ticket, filled in; Save ticket saves it to Tickets', (tester) async {
    await pump(tester, [train]);
    await tester.tap(find.byType(TicketCard));
    await tester.pumpAndSettle();
    final sheet = find.byType(TripSheet);
    expect(find.descendant(of: sheet, matching: find.text('Check this ticket')), findsOneWidget);
    expect(find.textContaining('From an SMS · 14 Nov, 8:05 pm'), findsOneWidget);
    expect(find.text('Filled in from the SMS'), findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Bus')),
      findsNothing,
      reason: 'no Train / Bus switch',
    );
    expect(find.text('Delete ticket'), findsNothing);
    expect(tester.widget<TextField>(find.byKey(TripSheet.referenceKey)).controller!.text, '4300000003');
    expect(
      (await tester.runAsync(() => travel.watchTrips().first))!,
      isEmpty,
      reason: 'nothing is saved until Save ticket',
    );

    await tester.tap(find.text('Save ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Saved ticket MS → TPJ'), findsOneWidget);
    expect(find.text('All caught up'), findsOneWidget);
    final saved = ((await tester.runAsync(() => travel.watchTrips().first))!).single;
    expect(
      (saved.number, saved.coach, saved.seat, saved.berth, saved.departMinute),
      ('12653', 'S7', '80', null, 23 * 60 + 30),
    );
    expect(saved.extras.chartPrepared, isFalse);
  });

  testWidgets('a bus SMS missing its places and time is orange, and Save waits for them', (tester) async {
    await pump(tester, [bus]);
    final colors = tester.element(find.text('From and to?')).colors;
    expect(tester.widget<Text>(find.text('From and to?')).style!.color, colors.review);
    expect(find.textContaining('· time?'), findsOneWidget);
    expect(find.text('TN00AA0005'), findsOneWidget);

    await tester.tap(find.byType(TicketCard));
    await tester.pumpAndSettle();
    expect(find.text('The SMS doesn’t say'), findsOneWidget);
    expect(find.text('Route'), findsNothing, reason: 'the route comes on the day (owner, 9 Dec 2026)');
    // The operator and boarding point are asked since a ticket PDF names
    // them (owner, 19 Dec 2026).
    expect(find.text('Operator'), findsOneWidget);
    expect(find.text('Boarding point'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(TripSheet.referenceKey)).controller!.text, 'T00000005');
    LoopdButton save() => tester.widget<LoopdButton>(find.widgetWithText(LoopdButton, 'Save ticket'));
    expect(save().onTap, isNull, reason: 'disabled until filled in');

    await tester.enterText(find.byKey(TripSheet.fromKey), 'Trichy');
    await tester.enterText(find.byKey(TripSheet.toKey), 'Chennai');
    expect(save().onTap, isNull, reason: 'still no time');
    await tester.tap(find.byKey(TripSheet.timeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(save().onTap, isNotNull);
    await tester.tap(find.text('Save ticket'));
    await tester.pumpAndSettle();
    final saved = ((await tester.runAsync(() => travel.watchTrips().first))!).single;
    expect((saved.kind, saved.from, saved.reference, saved.operator), (TripKind.bus, 'Trichy', 'T00000005', 'TNSTC'));
    expect(saved.number, '700A', reason: 'the route is kept, though not asked');
    expect(saved.extras.vehicle, 'TN00AA0005');
    expect(saved.extras.conductorPhone, '9000000015');
  });

  testWidgets('a ticket SMS for a saved PNR changes that ticket', (tester) async {
    await pump(tester, []);
    final id = await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60,
        seat: '12',
        reference: '4300000003',
      ),
    );
    await tickets.ingest([train]);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TicketCard));
    await tester.pumpAndSettle();
    // The SMS's seat number replaces the saved one (owner, 19 Dec 2026: the
    // number is the seat).
    expect(tester.widget<TextField>(find.byKey(TripSheet.seatKey)).controller!.text, '80');
    await tester.tap(find.text('Save ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Saved changes to MS → TPJ'), findsOneWidget);
    final trips = (await tester.runAsync(() => travel.watchTrips().first))!;
    expect(trips.single.id, id);
    expect(trips.single.departMinute, 23 * 60 + 30);
  });

  testWidgets('a slide to the right saves a complete one as the SMS says, and Undo takes it back', (tester) async {
    await pump(tester, [train]);
    await tester.slideRight();
    expect(find.text('Saved ticket MS → TPJ'), findsOneWidget);
    expect(find.text('All caught up'), findsOneWidget);
    Future<List<Trip>> trips() async => (await tester.runAsync(() => travel.watchTrips().first))!;
    final saved = (await trips()).single;
    expect((saved.number, saved.coach, saved.seat, saved.departMinute), ('12653', 'S7', '80', 23 * 60 + 30));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await trips(), isEmpty);
    expect(find.byType(TicketCard), findsOneWidget);
  });

  testWidgets('saved over the ticket with its PNR, Undo puts that one back as it was', (tester) async {
    await pump(tester, []);
    final id = await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60,
        arriveMinute: 5 * 60,
        seat: '12',
        reference: '4300000003',
      ),
    );
    await tickets.ingest([train]);
    await tester.pumpAndSettle();
    await tester.slideRight();
    expect(find.text('Saved changes to MS → TPJ'), findsOneWidget);
    Future<Trip> trip() async => (await tester.runAsync(() => travel.watchTrips().first))!.single;
    final changed = await trip();
    expect((changed.id, changed.seat, changed.arriveMinute), (id, '80', 5 * 60), reason: 'the arrival is kept');
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final back = await trip();
    expect((back.id, back.seat, back.departMinute), (id, '12', 23 * 60));
    expect(find.byType(TicketCard), findsOneWidget);
  });

  testWidgets('one with something missing opens instead of saving', (tester) async {
    await pump(tester, [bus]);
    await tester.slideRight();
    expect(find.text('Check this ticket'), findsOneWidget);
    expect((await tester.runAsync(() => travel.watchTrips().first))!, isEmpty);
  });

  testWidgets('a slide to the left takes it out, with Undo', (tester) async {
    await pump(tester, [train]);
    await tester.slideLeft();
    expect(find.text('Deleted the ticket SMS'), findsOneWidget);
    expect(find.text('MS → TPJ'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('MS → TPJ'), findsOneWidget);
  });

  testWidgets("with only tickets waiting, Today's stack shows the ticket", (tester) async {
    await pump(tester, [train], home: const Scaffold(body: SingleChildScrollView(child: ReviewStack())));
    expect(find.text('Waiting for confirmation'), findsOneWidget);
    expect(find.byType(TicketCard), findsOneWidget);
  });
}
