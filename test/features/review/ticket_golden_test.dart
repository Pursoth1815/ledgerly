@Tags(['golden'])
library;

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
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';
import 'package:loopd/features/travel/travel.dart';

import '../../support/fake_ticket_files.dart';
import '../../support/golden_fonts.dart';

/// Visual tests for ticket SMS: the Review Inbox's Tickets section (mockup
/// T4) and Check this ticket (T5), in both themes (Mac only), and on a small
/// phone with large text. Everything is made up, as in the mockups.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 14, 20, 5);

  final messages = [
    IncomingSms(
      address: 'AX-SETCTN-S',
      body:
          '* TNSTC * PNR:T00000005, DOJ:21/11/2026, Conductor Mobile No: 9000000015, Vehicle No:TN00AA0005, '
          'Route No:700A,Platform No:3.',
      receivedAt: now.subtract(const Duration(minutes: 1)),
    ),
    IncomingSms(
      address: 'VM-IRSMSA-S',
      body:
          'PNR-4300000003\nTrn:12653\nDt:19-11-26 Dep.Time-23:30 Hrs.\nFrm MS to TPJ\nCls:SL\nP1-S7,80\n'
          'Chart Not Prepared',
      receivedAt: now,
    ),
  ];

  late TicketInbox tickets;

  Future<void> pump(WidgetTester tester, {Brightness brightness = Brightness.dark, bool small = false}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    final travel = TravelEngine(database, clock: () => now);
    tickets = TicketInbox(database, travel, clock: () => now);
    await tickets.ingest(messages);
    if (small) {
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
          captureInboxEngineProvider.overrideWithValue(CaptureInboxEngine(database, ledger)),
          travelEngineProvider.overrideWithValue(travel),
          ticketInboxProvider.overrideWithValue(tickets),
          ticketFilesProvider.overrideWithValue(FakeTicketFiles()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: ReviewInboxScreen(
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

  Future<void> review(WidgetTester tester, String route) async {
    final card = find.ancestor(of: find.text(route), matching: find.byType(TicketCard));
    await tester.tap(find.descendant(of: card, matching: find.byKey(TicketCard.reviewKey)));
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final name = brightness.name;
    Future<void> matches(String screen) =>
        expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${screen}_$name.png'));

    testWidgets('T4, Review Inbox: tickets, $name', (tester) async {
      await pump(tester, brightness: brightness);
      await matches('ticket_inbox');
    });

    testWidgets('T5, Check this ticket, a bus missing its time, $name', (tester) async {
      await pump(tester, brightness: brightness);
      await review(tester, 'From and to?');
      await matches('ticket_check_bus');
    });

    testWidgets('T5, Check this ticket, a train, $name', (tester) async {
      await pump(tester, brightness: brightness);
      await review(tester, 'MS → TPJ');
      await matches('ticket_check_train');
    });
  }

  testWidgets('T4 and T5 on a small phone with large text', (tester) async {
    await pump(tester, small: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/ticket_inbox_small.png'));
    await review(tester, 'From and to?');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/ticket_check_bus_small.png'));
  });
}
