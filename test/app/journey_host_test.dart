import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/features/travel/travel.dart';

import '../support/fake_journey_platform.dart';
import '../support/pump_loopd_app.dart';

/// The app's side of the journey notifications (ADR 0008, mockups T7 and
/// T8), in the whole app. Everything is made up.
void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  late String ticketId;

  /// A ticket still to come, with its PDF.
  Future<void> aTicket(AppDatabase database) async {
    ticketId = await TravelEngine(database).add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2030, 1, 9),
        departMinute: 23 * 60 + 30,
        number: '12653',
        file: const TicketFile(id: 'f1', kind: TicketFileKind.pdf),
      ),
    );
  }

  testWidgets('every saved ticket is sent to Kotlin at the start', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(tester, journeys: journeys, seed: aTicket);
    await settle(tester);
    expect(journeys.synced.last.map((notice) => notice.tripId), [ticketId]);
    expect(journeys.synced.last.single.kicker, 'TRAIN 12653');
  });

  testWidgets('with a ticket to come, notifications are asked, then Allow alarms, once', (tester) async {
    final journeys = FakeJourneyPlatform(needsPermission: true, exact: false);
    await pumpLoopdApp(tester, journeys: journeys, seed: aTicket);
    await settle(tester);
    expect(journeys.permissionAsks, 1);
    expect(find.byType(AllowAlarmsSheet), findsOneWidget);
    expect(find.text('Ring on time'), findsOneWidget);
    expect(journeys.asked, isTrue);

    await tester.tap(find.byKey(AllowAlarmsSheet.notNowKey));
    await settle(tester);
    expect(find.byType(AllowAlarmsSheet), findsNothing);
    expect(journeys.settingsOpened, 0);

    // Coming back to Loopd asks nothing again.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(find.byType(AllowAlarmsSheet), findsNothing);
    expect(journeys.permissionAsks, 1);
  });

  testWidgets('Open Android settings opens Alarms & reminders', (tester) async {
    final journeys = FakeJourneyPlatform(exact: false);
    await pumpLoopdApp(tester, journeys: journeys, seed: aTicket);
    await settle(tester);
    await tester.tap(find.byKey(AllowAlarmsSheet.openKey));
    await settle(tester);
    expect(journeys.settingsOpened, 1);
  });

  testWidgets('nothing is asked with no ticket, once asked, or when alarms are allowed', (tester) async {
    final none = FakeJourneyPlatform(needsPermission: true, exact: false);
    await pumpLoopdApp(tester, journeys: none);
    await settle(tester);
    expect(none.permissionAsks, 0);
    expect(find.byType(AllowAlarmsSheet), findsNothing);

    final asked = FakeJourneyPlatform(exact: false, asked: true);
    await pumpLoopdApp(tester, journeys: asked, seed: aTicket);
    await settle(tester);
    expect(find.byType(AllowAlarmsSheet), findsNothing);

    final allowed = FakeJourneyPlatform();
    await pumpLoopdApp(tester, journeys: allowed, seed: aTicket);
    await settle(tester);
    expect(find.byType(AllowAlarmsSheet), findsNothing);
    expect(allowed.asked, isFalse);
  });

  testWidgets('a tap on the notification opens the ticket', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (database) async {
        await aTicket(database);
        journeys.opened = 'trip:$ticketId';
      },
    );
    await settle(tester);
    expect(find.byType(TicketPage), findsOneWidget);
    expect(find.byType(ShowTicketPage), findsNothing);
  });

  testWidgets('Show ticket opens the ticket PDF over its page', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (database) async {
        await aTicket(database);
        journeys.opened = 'show:$ticketId';
      },
    );
    await settle(tester);
    expect(find.byType(ShowTicketPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(ShowTicketPage))).pop();
    await settle(tester);
    expect(find.byType(TicketPage), findsOneWidget);
  });

  late String plannedId;

  /// A planned train to book, with no ticket yet.
  Future<void> aPlannedTrip(AppDatabase database) async {
    plannedId = await TravelEngine(database)
        .add(TripInput(kind: TripKind.train, planned: true, from: 'MS', to: 'MDU', date: DateTime(2030, 1, 9)));
  }

  testWidgets('every planned trip is sent to Kotlin for its Book by reminder', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(tester, journeys: journeys, seed: aPlannedTrip);
    await settle(tester);
    expect(journeys.bookBySynced.last.map((notice) => notice.tripId), [plannedId]);
    expect(journeys.bookBySynced.last.single.headline, 'Book today');
  });

  testWidgets('with only a planned trip, notifications are asked too', (tester) async {
    final journeys = FakeJourneyPlatform(needsPermission: true);
    await pumpLoopdApp(tester, journeys: journeys, seed: aPlannedTrip);
    await settle(tester);
    expect(journeys.permissionAsks, 1);
  });

  testWidgets('a tap on the Book by reminder opens the planned trip', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (database) async {
        await aPlannedTrip(database);
        journeys.opened = 'trip:$plannedId';
      },
    );
    await settle(tester);
    expect(find.byType(PlannedTripPage), findsOneWidget);
    expect(find.byType(TripSheet), findsNothing);
  });

  testWidgets('I booked it opens the sheet to add the ticket, over the planned trip', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (database) async {
        await aPlannedTrip(database);
        journeys.opened = 'book:$plannedId';
      },
    );
    await settle(tester);
    expect(find.byType(PlannedTripPage), findsOneWidget);
    expect(find.byType(TripSheet), findsOneWidget);
    expect(find.text('Save ticket'), findsOneWidget);
  });

  testWidgets('a deleted ticket opens the Travel list', (tester) async {
    final journeys = FakeJourneyPlatform()..opened = 'show:gone';
    await pumpLoopdApp(tester, journeys: journeys);
    await settle(tester);
    expect(find.byType(TravelScreen), findsOneWidget);
    expect(find.byType(TicketPage), findsNothing);
  });
}
