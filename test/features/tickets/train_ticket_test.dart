import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/tickets/presentation/train_ticket.dart';

import '../../support/golden_fonts.dart';

/// The train ticket (39a, 39b, 39d and 39e). Every place and number is made up.
void main() {
  setUpAll(loadGoldenFonts);
  final now = DateTime(2026, 11, 15, 9);

  Trip train({
    String from = 'MS',
    String to = 'TPJ',
    int minute = 23 * 60 + 30,
    String? travelClass = 'SL',
    String? coach = 'S7',
    String? seat = '80',
    String? berth,
  }) => Trip(
    id: 'x',
    kind: TripKind.train,
    planned: false,
    from: from,
    to: to,
    date: DateTime(2026, 11, 19),
    departMinute: minute,
    number: '12653',
    travelClass: travelClass,
    coach: coach,
    seat: seat,
    berth: berth,
    reference: '4100000001',
  );

  Future<void> pump(WidgetTester tester, List<Widget> tickets, {double width = 400, double text = 1}) async {
    tester.view.physicalSize = Size(width, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: loopdTheme(Brightness.dark),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: text,
          maxScaleFactor: text,
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                for (final ticket in tickets) Padding(padding: const EdgeInsets.only(bottom: 12), child: ticket),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget opened(Trip trip) => TrainTicket(trip: trip, now: now, onArrival: () {});

  test('the sky follows when the train leaves', () {
    TrainSky at(int hour, [int minute = 0]) => TrainSky.at(hour * 60 + minute);
    expect([at(5), at(11, 59)], everyElement(TrainSky.morning));
    expect([at(12), at(18, 59)], everyElement(TrainSky.evening));
    expect([at(19), at(0), at(4, 59), TrainSky.at(null)], everyElement(TrainSky.night));
  });

  testWidgets('a seater shows its seat, and a berth it does not know is not drawn', (tester) async {
    await pump(tester, [opened(train(travelClass: '2S', coach: 'D5', seat: '23', berth: 'WS'))]);
    expect(find.text('Seater'), findsOneWidget);
    expect(find.text('23'), findsOneWidget);
    expect(find.text('LB'), findsNothing);

    await pump(tester, [opened(train())]);
    expect(find.text('Seat'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(find.text('LB'), findsNothing);
  });

  testWidgets('2 AC has no middle berth, and 1 AC no side ones', (tester) async {
    await pump(tester, [opened(train(travelClass: '2A', berth: 'LB'))]);
    expect(find.text('80 LB'), findsOneWidget);
    expect(find.text('MB'), findsNothing);
    expect(find.text('SU'), findsOneWidget);
    await pump(tester, [opened(train(travelClass: '1A', berth: 'LB'))]);
    expect(find.text('SU'), findsNothing);
  });

  testWidgets('long station names and large text stay inside the ticket', (tester) async {
    final trip = train(from: 'Tiruchirappalli Junction', to: 'Chennai Egmore', berth: 'SU');
    await pump(tester, [TrainPass(trip: trip, now: now), opened(trip)], width: 360, text: 1.3);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('Chennai Egmore').first).right, lessThan(340));
  });

  testWidgets('the three skies, the seater and the unknown berth', tags: 'golden', (tester) async {
    await pump(tester, [
      TrainPass(
        trip: train(minute: 6 * 60, travelClass: '2S', coach: 'D5', seat: '23'),
        now: now,
      ),
      TrainPass(
        trip: train(minute: 17 * 60, berth: 'UB'),
        now: now,
      ),
      opened(train(minute: 6 * 60, travelClass: '2S', coach: 'D5', seat: '23', berth: 'WS')),
      opened(train(minute: 17 * 60)),
    ]);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/train_skies_dark.png'));
  });
}
