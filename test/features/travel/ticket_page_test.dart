import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/platform/journey_platform.dart';
import 'package:loopd/core/platform/screen_brightness.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/core/routing/route_paths.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/travel/travel.dart';

import '../../support/fake_journey_platform.dart';
import '../../support/fake_ticket_files.dart';

/// Records the brightness asked for, instead of the phone's window.
class FakeScreenBrightness implements ScreenBrightness {
  final calls = <bool>[];

  @override
  Future<void> full(bool on) async => calls.add(on);
}

/// A ticket's page and Show ticket (mockups 6b, 6c and T6). Every place,
/// number and reference is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 9);
  late FakeScreenBrightness brightness;
  late FakeTicketFiles files;
  const pdf = TicketFile(id: 'f1', kind: TicketFileKind.pdf, pages: 2);

  TripInput ticket(TripKind kind, {TicketFile? file}) => TripInput(
    kind: kind,
    planned: false,
    from: kind == TripKind.train ? 'MS' : 'Trichy',
    to: kind == TripKind.train ? 'TPJ' : 'Chennai',
    date: DateTime(2026, 11, 19),
    departMinute: 23 * 60 + 30,
    number: kind == TripKind.train ? '12653' : '700A',
    operator: kind == TripKind.bus ? 'TNSTC' : null,
    travelClass: 'SL',
    coach: 'S7',
    berth: kind == TripKind.train ? '80' : null,
    seat: kind == TripKind.bus ? '14' : null,
    reference: kind == TripKind.train ? '4100000001' : 'T00000000',
    file: file,
  );

  /// Opens the Travel tab with [kind]'s ticket saved, then its page.
  Future<(TravelEngine, String)> pumpTicket(
    WidgetTester tester,
    TripKind kind, {
    TicketFile? file,
    FakeJourneyPlatform? journeys,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final travel = TravelEngine(database, clock: () => now);
    final id = await tester.runAsync(() => travel.add(ticket(kind, file: file))) ?? '';
    brightness = FakeScreenBrightness();
    files = FakeTicketFiles();
    tester.view.physicalSize = const Size(1100, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: RoutePaths.travel,
      routes: [
        GoRoute(
          path: RoutePaths.travel,
          builder: (context, state) => const Scaffold(),
          routes: [
            GoRoute(
              path: 'ticket/:trip',
              builder: (context, state) => TicketPage(tripId: state.pathParameters['trip']!, clock: () => now),
            ),
          ],
        ),
        GoRoute(
          path: '/ticket/:trip',
          builder: (context, state) => ShowTicketPage(tripId: state.pathParameters['trip']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          travelEngineProvider.overrideWithValue(travel),
          screenBrightnessProvider.overrideWithValue(brightness),
          ticketFilesProvider.overrideWithValue(files),
          journeyPlatformProvider.overrideWithValue(journeys ?? FakeJourneyPlatform()),
        ],
        child: MaterialApp.router(theme: loopdTheme(Brightness.dark), routerConfig: router),
      ),
    );
    router.push(RoutePaths.ticket(id)).ignore();
    await tester.pumpAndSettle();
    return (travel, id);
  }

  Future<Trip> saved(WidgetTester tester, TravelEngine travel, String id) async =>
      (await tester.runAsync(() => travel.trip(id)))!;

  testWidgets('a train ticket shows what it says, and takes an arrival time', (tester) async {
    final (travel, id) = await pumpTicket(tester, TripKind.train);
    expect(find.text('Thu 19 Nov · in 4 days'), findsOneWidget);
    expect(find.text('TRAIN · 12653'), findsOneWidget);
    expect(find.text('Booked'), findsOneWidget);
    expect(find.text('MS'), findsOneWidget);
    expect(find.text('23:30'), findsOneWidget);
    for (final text in ['Coach', 'S7', 'Berth', '80', 'Class', 'SL', '410 000 0001']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    await tester.tap(find.text('+ Arrival time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('+ Arrival time'), findsNothing);
    expect((await saved(tester, travel, id)).arriveMinute, 23 * 60 + 30);
    expect(find.text('23:30'), findsNWidgets(2));

    // Editing the ticket keeps its arrival time.
    await tester.tap(find.byKey(TicketPage.editKey));
    await tester.pumpAndSettle();
    expect(find.byType(TripSheet), findsOneWidget);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect((await saved(tester, travel, id)).arriveMinute, 23 * 60 + 30);
  });

  testWidgets('the Reminders list shows the two journey notifications', (tester) async {
    await pumpTicket(tester, TripKind.train);
    await tester.scrollUntilVisible(find.text('Ticket on lock screen'), 200);
    expect(find.text('Reminder with a countdown'), findsOneWidget);
    expect(find.text('2 hours before departure'), findsOneWidget);
    expect(find.text('Thu 21:30'), findsOneWidget);
    expect(find.text('15 minutes before · stays until Done'), findsOneWidget);
    expect(find.text('Thu 23:15'), findsOneWidget);
  });

  testWidgets('without exact alarms the Reminders list says both come 10 minutes earlier', (tester) async {
    await pumpTicket(tester, TripKind.bus, journeys: FakeJourneyPlatform(exact: false));
    await tester.scrollUntilVisible(find.text('Ticket on lock screen'), 200);
    expect(find.text('2 hours 10 minutes before departure'), findsOneWidget);
    expect(find.text('Thu 21:20'), findsOneWidget);
    expect(find.text('25 minutes before · stays until Done'), findsOneWidget);
    expect(find.text('Thu 23:05'), findsOneWidget);
  });

  testWidgets('with no journey notifications on this phone there is no Reminders list', (tester) async {
    await pumpTicket(tester, TripKind.train, journeys: FakeJourneyPlatform()..isAvailable = false);
    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    expect(find.text('Reminders'), findsNothing);
  });

  testWidgets('a bus ticket shows its operator, route and seat', (tester) async {
    await pumpTicket(tester, TripKind.bus);
    expect(find.text('BUS · TNSTC'), findsOneWidget);
    for (final text in ['Route', '700A', 'Seat', '14', 'T00000000']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Coach'), findsNothing);
  });

  testWidgets('Show ticket opens the file at full brightness; the sun turns it off and on', (tester) async {
    await pumpTicket(tester, TripKind.train, file: pdf);
    await tester.tap(find.byKey(TicketPage.showKey));
    await tester.pumpAndSettle();
    expect(find.byKey(ShowTicketPage.fileViewKey), findsOneWidget);
    expect(find.text('Train 12653 · MS → TPJ'), findsOneWidget);
    expect(find.text('Thu 19 Nov · 23:30'), findsOneWidget);
    expect(find.text('Big pass'), findsNothing);
    expect(files.opened, ['f1']);
    expect(find.text('Pinch to zoom · opened from this phone, with no internet'), findsOneWidget);
    expect(brightness.calls, [true]);
    await tester.tap(find.byKey(ShowTicketPage.brightnessKey));
    await tester.pump();
    expect(brightness.calls, [true, false]);
    await tester.tap(find.byKey(ShowTicketPage.brightnessKey));
    await tester.pump();
    expect(brightness.calls, [true, false, true]);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(ShowTicketPage), findsNothing);
    expect(brightness.calls.last, false);
  });

  testWidgets('the page closes once the ticket is deleted', (tester) async {
    final (travel, id) = await pumpTicket(tester, TripKind.train);
    await tester.runAsync(() => travel.delete(id));
    await tester.pumpAndSettle();
    expect(find.byType(TicketPage), findsNothing);
  });

  Future<void> openEdit(WidgetTester tester) async {
    await tester.tap(find.byKey(TicketPage.editKey));
    await tester.pumpAndSettle();
  }

  Future<void> scrollToFile(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find.descendant(of: find.byType(TripSheet), matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a PDF is attached in the sheet, saved with the ticket, and removed again', (tester) async {
    final (travel, id) = await pumpTicket(tester, TripKind.train);
    expect(find.byKey(TicketPage.showKey), findsNothing);
    expect(find.byKey(TicketPage.attachKey), findsOneWidget);
    await openEdit(tester);
    files.picked = pdf;
    await scrollToFile(tester, find.byKey(TripSheet.attachKey));
    await tester.tap(find.byKey(TripSheet.attachKey));
    await tester.pumpAndSettle();
    expect(find.text('Ticket PDF · 2 pages'), findsOneWidget);
    expect(find.text('Kept encrypted on this phone'), findsOneWidget);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect((await saved(tester, travel, id)).file, pdf);
    expect(find.byKey(TicketPage.showKey), findsOneWidget);
    expect(find.byKey(TicketPage.attachKey), findsNothing);

    await openEdit(tester);
    await scrollToFile(tester, find.byKey(TripSheet.removeFileKey));
    await tester.tap(find.byKey(TripSheet.removeFileKey));
    await tester.pumpAndSettle();
    expect(find.byKey(TripSheet.attachKey), findsOneWidget);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect((await saved(tester, travel, id)).file, isNull);
    expect(find.byKey(TicketPage.showKey), findsNothing);
  });

  testWidgets('the ticket page attaches a file at once, with a loader while it is added', (tester) async {
    final (travel, id) = await pumpTicket(tester, TripKind.bus);
    final gate = Completer<void>();
    files
      ..picked = pdf
      ..pickGate = gate;
    await tester.tap(find.byKey(TicketPage.attachKey));
    await tester.pump();
    expect(find.text(TicketFileLoading.text), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(TicketFileLoading.text), findsNothing);
    expect((await saved(tester, travel, id)).file, pdf);
    expect(find.byKey(TicketPage.showKey), findsOneWidget);
  });

  testWidgets('a file that cannot be kept says why, and nothing is attached', (tester) async {
    await pumpTicket(tester, TripKind.bus);
    await openEdit(tester);
    files.pickFailure = FileFailure.tooBig;
    await scrollToFile(tester, find.byKey(TripSheet.attachKey));
    await tester.tap(find.byKey(TripSheet.attachKey));
    await tester.pumpAndSettle();
    expect(find.text('That file is over 20 MB. Pick a smaller one.'), findsOneWidget);
    expect(find.text('Kept encrypted on this phone'), findsNothing);
  });

  testWidgets('a missing file says so in Show ticket', (tester) async {
    await pumpTicket(tester, TripKind.train, file: pdf);
    files.openFailure = FileFailure.missing;
    await tester.tap(find.byKey(TicketPage.showKey));
    await tester.pumpAndSettle();
    expect(find.text('The ticket file is not on this phone. Attach it again from Edit.'), findsOneWidget);
  });

  testWidgets('the sheet edits the arrival time, berth and seat no.', (tester) async {
    final (travel, id) = await pumpTicket(tester, TripKind.train);
    await openEdit(tester);
    expect(find.text('Arrival time'), findsOneWidget);
    await tester.tap(find.byKey(TripSheet.arrivalKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(TripSheet.seatKey), '45');
    await tester.enterText(find.byKey(TripSheet.berthKey), '12');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    final trip = await saved(tester, travel, id);
    expect((trip.arriveMinute, trip.berth, trip.seat), (23 * 60 + 30, '12', '45'));
    for (final text in ['Berth', '12', 'Seat', '45']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });
}
