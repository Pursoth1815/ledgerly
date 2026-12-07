import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/routing/route_paths.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/travel/travel.dart';

/// The Travel tab, the trip sheet and a planned trip (mockups 6, T1 to T3),
/// on a phone-sized screen. Every place, number and reference is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 9); // a Sunday

  Future<TravelEngine> pumpTravel(WidgetTester tester, {Future<void> Function(TravelEngine travel)? seed}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final travel = TravelEngine(database, clock: () => now);
    await seed?.call(travel);
    tester.view.physicalSize = const Size(1100, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: RoutePaths.travel,
      routes: [
        GoRoute(
          path: RoutePaths.travel,
          builder: (context, state) => TravelScreen(clock: () => now),
          routes: [
            GoRoute(
              path: 'planned/:trip',
              builder: (context, state) => PlannedTripPage(tripId: state.pathParameters['trip']!, clock: () => now),
            ),
            GoRoute(
              path: 'ticket/:trip',
              builder: (context, state) => TicketPage(tripId: state.pathParameters['trip']!, clock: () => now),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), travelEngineProvider.overrideWithValue(travel)],
        child: MaterialApp.router(theme: loopdTheme(Brightness.dark), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return travel;
  }

  TripInput ticket(
    TripKind kind, {
    required int day,
    int minute = 23 * 60 + 30,
    String from = 'MS',
    String to = 'TPJ',
  }) => TripInput(
    kind: kind,
    planned: false,
    from: from,
    to: to,
    date: DateTime(2026, 11, day),
    departMinute: minute,
    number: kind == TripKind.train ? '12653' : '700A',
    operator: kind == TripKind.bus ? 'TNSTC' : null,
    travelClass: 'SL',
    coach: 'S7',
    seat: kind == TripKind.train ? '80' : '14',
  );

  Future<void> seedTrips(TravelEngine travel) async {
    await travel.add(ticket(TripKind.bus, day: 21, minute: 21 * 60 + 30, from: 'Trichy', to: 'Chennai'));
    await travel.add(ticket(TripKind.train, day: 19));
    await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: true,
        from: 'MAS',
        to: 'CBE',
        date: DateTime(2026, 11, 27),
        bookBy: DateTime(2026, 11, 20),
      ),
    );
    await travel.add(ticket(TripKind.train, day: 6));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  // The + button opens it on this tab (app_shell_test.dart).
  Future<void> openAddTrip(WidgetTester tester) async {
    showTripSheet(tester.element(find.byType(TravelScreen)), clock: () => now).ignore();
    await tester.pumpAndSettle();
  }

  testWidgets('with no trips, says so, with no Add trip button of its own', (tester) async {
    await pumpTravel(tester);
    expect(find.text('No upcoming trips'), findsOneWidget);
    expect(find.text('Earlier'), findsNothing);
    expect(find.text('+ Add trip'), findsNothing);
  });

  testWidgets('a trip that is over is not opened; swiped left, it shows Delete, with Undo', (tester) async {
    final travel = await pumpTravel(tester, seed: (travel) => travel.add(ticket(TripKind.train, day: 6)));
    final row = find.text('MS → TPJ');
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(TripSheet), findsNothing, reason: 'no edit for a finished trip');

    final trip = (await tester.runAsync(() => travel.watchTrips().first))!.single;
    final delete = find.byKey(ValueKey('earlier-delete-${trip.id}'));
    expect(delete.hitTestable(), findsNothing, reason: 'hidden while shut');
    final before = tester.getTopLeft(row).dx;
    await tester.drag(row, const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(row).dx, before - 64, reason: 'the whole card moved a little');
    final icon = tester.widget<ScaleTransition>(
      find.descendant(of: delete, matching: find.byType(ScaleTransition)).last,
    );
    expect(icon.scale.value, 1, reason: 'the icon has popped up');
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Deleted ticket'), findsOneWidget);
    expect(find.text('Earlier'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('MS → TPJ'), findsOneWidget);

    // A short drag shuts again.
    await tester.drag(find.text('MS → TPJ'), const Offset(-20, 0));
    await tester.pumpAndSettle();
    expect(delete.hitTestable(), findsNothing);
  });

  testWidgets('upcoming trips come soonest first, planned dashed; earlier ones below; filters', (tester) async {
    await pumpTravel(tester, seed: seedTrips);
    expect(
      find.bySemanticsLabel(RegExp(r'^Train · 12653, Booked, MS → TPJ, Thu 19 Nov · 23:30, in 4 days')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Bus · TNSTC, Booked, Trichy → Chennai, Sat 21 Nov · 21:30')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'^Planned · no ticket yet, Book by 20 Nov, MAS → CBE')), findsOneWidget);
    final top = [
      for (final route in ['MS → TPJ', 'Trichy → Chennai', 'MAS → CBE']) tester.getTopLeft(find.text(route).first).dy,
    ];
    expect(top, orderedEquals([...top]..sort()), reason: 'soonest first');
    await tester.dragUntilVisible(find.text('6 Nov'), find.byType(Scrollable).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('MS → TPJ, 12653 · SL · S7 / 80, 6 Nov'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Bus'));
    await tester.pumpAndSettle();
    expect(find.text('Trichy → Chennai'), findsOneWidget);
    expect(find.text('MS → TPJ'), findsNothing);
    expect(find.text('Earlier'), findsNothing, reason: 'no earlier bus trip');
  });

  testWidgets('a ticket needs its departure time, then shows in the list', (tester) async {
    await pumpTravel(tester);
    await openAddTrip(tester);
    expect(find.text('Add trip'), findsWidgets);
    await tester.enterText(find.byKey(TripSheet.fromKey), 'ms');
    await tester.enterText(find.byKey(TripSheet.toKey), 'tpj');
    await tester.pumpAndSettle();
    final save = find.bySemanticsLabel('Save ticket');
    expect(tester.getSemantics(save).flagsCollection.isEnabled.toBoolOrNull(), isFalse, reason: 'no time yet');

    await tester.tap(find.byKey(TripSheet.timeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TripSheet.swapKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(TripSheet.numberKey), '12654');
    await tapText(tester, 'Save ticket');
    expect(find.text('Saved ticket TPJ → MS'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Train · 12654, Booked, TPJ → MS, Sun 15 Nov · 00:00, today')),
      findsNothing,
      reason: 'midnight today has passed',
    );
    expect(find.text('TPJ → MS'), findsOneWidget, reason: 'it is under Earlier');
  });

  testWidgets('editing a ticket has no Train / Bus switch', (tester) async {
    await pumpTravel(tester, seed: (travel) => travel.add(ticket(TripKind.train, day: 19)));
    await tester.tap(find.text('MS → TPJ'));
    await tester.pumpAndSettle();
    // The ticket's page opens; Edit is at its top.
    await tester.tap(find.byKey(TicketPage.editKey));
    await tester.pumpAndSettle();
    expect(find.text('Edit ticket'), findsOneWidget);
    final sheet = find.byType(TripSheet);
    expect(find.descendant(of: sheet, matching: find.text('Train')), findsNothing);
    expect(find.descendant(of: sheet, matching: find.text('Bus')), findsNothing);
    expect(find.descendant(of: sheet, matching: find.text('I have a ticket')), findsNothing);
  });

  testWidgets('a planned train reminds when booking opens; Tatkal the day before, by class', (tester) async {
    await pumpTravel(tester);
    await openAddTrip(tester);
    await tapText(tester, 'Planned, no ticket yet');
    expect(find.text('Plan a trip'), findsOneWidget);
    expect(find.byKey(TripSheet.timeKey), findsNothing, reason: 'a planned trip has no time');
    await tester.enterText(find.byKey(TripSheet.fromKey), 'MAS');
    await tester.enterText(find.byKey(TripSheet.toKey), 'CBE');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Remind me at, When train booking opens, 8:00 am'), findsOneWidget);

    await tapText(tester, 'Tatkal');
    expect(find.text('Sat 14 Nov'), findsOneWidget, reason: 'Tatkal opens the day before');
    expect(find.text('10:00 am ›'), findsOneWidget);
    await tapText(tester, 'Non-AC');
    expect(find.bySemanticsLabel('Remind me at, When Tatkal Non-AC booking opens, 11:00 am'), findsOneWidget);
    final bus = find.descendant(of: find.byType(TripSheet), matching: find.text('Bus'));
    await tester.ensureVisible(bus);
    await tester.pumpAndSettle();
    await tester.tap(bus);
    await tester.pumpAndSettle();
    expect(find.text('Tatkal'), findsNothing, reason: 'a bus has no Tatkal');
    expect(find.bySemanticsLabel('Remind me at, When bus booking opens, 10:00 am'), findsOneWidget);
  });

  testWidgets('a planned trip: its page, the ticket added in its place, and delete with Undo', (tester) async {
    final travel = await pumpTravel(
      tester,
      seed: (travel) => travel.add(
        TripInput(
          kind: TripKind.train,
          planned: true,
          from: 'MAS',
          to: 'CBE',
          date: DateTime(2026, 11, 27),
          quota: TripQuota.tatkal,
          tatkalClass: TatkalClass.nonAc,
        ),
      ),
    );
    await tester.tap(find.text('MAS → CBE'));
    await tester.pumpAndSettle();
    expect(find.text('Fri 27 Nov · in 12 days'), findsOneWidget);
    expect(find.text('Book by Thu 26 Nov'), findsOneWidget);
    expect(find.text('A reminder at 11:00 am, when Tatkal Non-AC booking opens'), findsOneWidget);

    await tester.tap(find.byKey(PlannedTripPage.deleteKey));
    await tester.pumpAndSettle();
    expect(find.text('Deleted planned trip'), findsOneWidget);
    expect(find.text('No upcoming trips'), findsOneWidget, reason: 'the page closed');
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => travel.watchTrips().first), hasLength(1));

    await tester.tap(find.text('MAS → CBE'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PlannedTripPage.bookedKey));
    await tester.pumpAndSettle();
    expect(find.text('Add the ticket'), findsOneWidget);
    expect(find.text('MAS'), findsWidgets, reason: 'the route is filled in');
    expect(
      find.descendant(of: find.byType(TripSheet), matching: find.text('Bus')),
      findsNothing,
      reason: 'kind is kept',
    );
    await tester.tap(find.byKey(TripSheet.timeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Save ticket');
    expect(find.text('Added the ticket for MAS → CBE'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Train, Booked, MAS → CBE, Fri 27 Nov · 00:00')), findsOneWidget);
    final trips = (await tester.runAsync(() => travel.watchTrips().first))!;
    expect((trips.single.planned, trips.single.bookBy), (false, null));
  });

  testWidgets('an upcoming ticket swiped left shows Delete, with Undo; a tap still opens it', (tester) async {
    final travel = await pumpTravel(
      tester,
      seed: (travel) => travel.add(ticket(TripKind.bus, day: 21, from: 'Trichy', to: 'Chennai')),
    );
    final trip = (await tester.runAsync(() => travel.watchTrips().first))!.single;
    final delete = find.byKey(ValueKey('upcoming-delete-${trip.id}'));
    expect(delete.hitTestable(), findsNothing, reason: 'hidden while shut');
    await tester.drag(find.text('Trichy → Chennai'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Deleted ticket'), findsOneWidget);
    expect(find.text('Trichy → Chennai'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trichy → Chennai'));
    await tester.pumpAndSettle();
    expect(find.byType(TicketPage), findsOneWidget);
  });

  testWidgets('an upcoming ticket opens its page', (tester) async {
    await pumpTravel(tester, seed: (travel) => travel.add(ticket(TripKind.train, day: 19)));
    await tester.tap(find.text('MS → TPJ'));
    await tester.pumpAndSettle();
    expect(find.byType(TicketPage), findsOneWidget);
    expect(find.text('TRAIN · 12653'), findsOneWidget);
  });
}
