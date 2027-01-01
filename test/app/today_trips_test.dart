import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/features/tickets/tickets.dart';

import '../support/fake_journey_platform.dart';
import '../support/pump_loopd_app.dart';

/// Today's Trips this week (mockup 1, proposal section 3), in the whole
/// app. Everything is made up.
void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  final today = DateTime.now();
  DateTime inDays(int days) => DateTime(today.year, today.month, today.day + days);
  late String busId;

  /// A TNSTC bus in two days, with its travel-day SMS read; a train in nine.
  Future<void> seed(AppDatabase database) async {
    final travel = TravelEngine(database);
    busId = await travel.add(
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: inDays(2),
        departMinute: 21 * 60 + 30,
        number: '700A',
        operator: 'TNSTC',
      ),
    );
    await travel.addExtras(
      busId,
      const TicketExtras(vehicle: 'TN00N0000', conductorPhone: '9000000001', platform: '4'),
    );
    await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: inDays(9),
        departMinute: 23 * 60 + 30,
      ),
    );
    // A planned trip has no ticket yet: not on the card.
    await travel.add(TripInput(kind: TripKind.train, planned: true, from: 'MAS', to: 'CBE', date: inDays(3)));
  }

  testWidgets('a ticket in the next seven days is on Today; later ones and planned trips are not', (tester) async {
    await pumpLoopdApp(tester, journeys: FakeJourneyPlatform(), seed: seed);
    await settle(tester);
    expect(find.byType(TripsWeekCard), findsOneWidget);
    expect(find.text('Trichy'), findsOneWidget);
    expect(find.text('TPJ'), findsNothing);
    expect(find.text('MAS'), findsNothing);
    expect(find.text('Bus TN00N0000 · Platform 4'), findsOneWidget);
  });

  testWidgets('Call conductor opens the dialer, and a tap opens the ticket', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(tester, journeys: journeys, seed: seed);
    await settle(tester);
    // The ticket is tall: Call conductor is under it.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Call conductor')));
    await settle(tester);
    expect(journeys.dialled, ['9000000001']);

    await tester.tap(find.text('Trichy'));
    await settle(tester);
    expect(find.byType(TicketPage), findsOneWidget);
    // It slides over Today and goes back to it, never through Tickets
    // (owner, 31 Dec 2026).
    expect(find.byType(LoopdTabBar).hitTestable(), findsNothing);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.byType(TicketPage), findsNothing);
    expect(find.byType(TripsWeekCard).hitTestable(), findsOneWidget);
  });

  testWidgets('later tickets are behind the soonest, and a tap on them opens Tickets', (tester) async {
    await pumpLoopdApp(
      tester,
      journeys: FakeJourneyPlatform(),
      seed: (database) async {
        await seed(database);
        await TravelEngine(database).add(
          TripInput(kind: TripKind.train, planned: false, from: 'TPJ', to: 'MS', date: inDays(4), departMinute: 480),
        );
      },
    );
    await settle(tester);
    expect(find.text('Trichy'), findsOneWidget);
    expect(find.text('TPJ'), findsNothing);
    tester.semantics.tap(find.semantics.byLabel('1 more trip this week, open Tickets'));
    await settle(tester);
    expect(find.byType(TicketsScreen).hitTestable(), findsOneWidget);
  });

  testWidgets('with no ticket this week there is no card', (tester) async {
    await pumpLoopdApp(tester, journeys: FakeJourneyPlatform());
    await settle(tester);
    expect(find.byType(TripsWeekCard), findsNothing);
  });
}
