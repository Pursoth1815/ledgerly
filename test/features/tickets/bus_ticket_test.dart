import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/tickets/presentation/bus_plans.dart';
import 'package:loopd/features/tickets/presentation/bus_ticket.dart';

import '../../support/golden_fonts.dart';

/// The bus ticket (39a, 39c and 39f). Every place and number is made up.
void main() {
  setUpAll(loadGoldenFonts);
  final now = DateTime(2026, 11, 15, 9);

  Trip bus({
    String from = 'Trichy',
    String to = 'Chennai',
    String? operator = 'SETC',
    String? travelClass = 'AC SLEEPER SEATER',
    String? seat = '7UB',
    String? reference = 'T00000009',
    String? boardingPoint = 'Central bus stand, bay 4',
    TicketExtras extras = const TicketExtras(),
  }) => Trip(
    id: 'x',
    kind: TripKind.bus,
    planned: false,
    from: from,
    to: to,
    date: DateTime(2026, 11, 21),
    departMinute: 21 * 60 + 30,
    number: '700A',
    operator: operator,
    travelClass: travelClass,
    seat: seat,
    reference: reference,
    boardingPoint: boardingPoint,
    extras: extras,
  );

  Future<void> pump(WidgetTester tester, List<Widget> tickets, {double width = 390, double text = 1}) async {
    tester.view.physicalSize = Size(width, 2000);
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

  Widget opened(Trip trip) => BusTicket(trip: trip, now: now, onArrival: () {});
  final plans = find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is BusPlanPainter);

  test('every plan has each seat once, with no number missing', () {
    for (final (plan, seats) in [
      (BusPlan.ultraDeluxe, 41),
      (BusPlan.ac, 40),
      (BusPlan.volvo, 51),
      (BusPlan.deluxe32, 52),
      (BusPlan.sleeperSeater, 31),
      (BusPlan.lowerBerthSeater, 21),
    ]) {
      final numbers = [
        for (final (left, right) in plan.rows)
          for (final seat in [...left, ...right]) ?int.tryParse(seat),
      ]..sort();
      expect(numbers, [for (var i = 1; i <= seats; i++) i], reason: plan.name);
    }
    Iterable<String> berths(BusPlan plan) => [
      for (final (left, right) in plan.rows)
        for (final seat in [...left, ...right])
          if (seat.endsWith('B')) seat,
    ];
    expect(berths(BusPlan.upperDeck), [for (var i = 1; i <= 15; i++) '${i}UB']);
    expect(berths(BusPlan.lowerBerthSeater), [for (var i = 1; i <= 5; i++) '${i}LB']);
  });

  test('the class of service and the seat pick the plan, or none', () {
    BusPlan? plan(String? travelClass, String seat) => busPlan(travelClass, busSeats(seat));
    expect(plan('AC', '14'), BusPlan.ac);
    expect(plan('ULTRA DELUXE', '41'), BusPlan.ultraDeluxe);
    expect(plan('AC VOLVO MULTI AXLE SEMI SLEEPER', '25'), BusPlan.volvo);
    expect(plan('DELUXE 3 X 2', '52'), BusPlan.deluxe32);
    expect(plan('NON AC SLEEPER SEATER', '12'), BusPlan.sleeperSeater);
    expect(plan('AC SLEEPER SEATER', '7UB'), BusPlan.upperDeck);
    expect(plan('NON AC LOWER BERTH SEATER', '2LB'), BusPlan.lowerBerthSeater);
    expect(plan('NON AC LOWER BERTH SEATER', '4LB, 5LB'), BusPlan.lowerBerthSeater);
    expect(plan('NON AC LOWER BERTH SEATER', '9LB'), isNull, reason: 'a seat the plan does not have');
    expect(plan('AC SLEEPER', '4'), isNull, reason: 'no plan for it yet');
    expect(plan('AC 3X2', '4'), isNull);
    expect(plan(null, '14'), isNull);
    expect(plan('AC', ''), isNull);
  });

  test('where the seat is, in words', () {
    expect(busSeatPlace(BusPlan.ultraDeluxe, '14'), ('Right side, aisle', '4th row from the front'));
    expect(busSeatPlace(BusPlan.ultraDeluxe, '39'), ('Right side, middle', 'Back row'));
    expect(busSeatPlace(BusPlan.volvo, '25'), ('Left side, window', '7th row from the front'));
    expect(busSeatPlace(BusPlan.deluxe32, '22'), ('Right side, middle', '5th row from the front'));
    expect(busSeatPlace(BusPlan.upperDeck, '7UB'), ('Upper deck, left side', '3rd berth from the front'));
    expect(busSeatPlace(BusPlan.lowerBerthSeater, '2LB'), ('Lower deck, left side', '2nd berth from the front'));
  });

  test('the class and the town read well', () {
    expect(busClassText('NON AC LOWER BERTH SEATER'), 'Non AC lower berth seater');
    expect(busClassText('AC VOLVO SEMI SLEEPER'), 'AC Volvo semi sleeper');
    expect(busClassText('A/C Sleeper (2+1)'), 'A/C Sleeper (2+1)');
    expect(busTown('CHENNAI-KILAMBAKKAM-KCBT'), ('CHENNAI', 'KILAMBAKKAM-KCBT'));
    expect(busTown('Trichy'), ('Trichy', null));
    expect(BusFront.of('AC VOLVO SEMI SLEEPER'), BusFront.volvo);
    expect(BusFront.of('A/C Semi Sleeper (2+2)'), BusFront.seater);
    expect(BusFront.of('NON AC LOWER BERTH SEATER'), BusFront.sleeper);
    expect(BusFront.of(null), BusFront.seater);
  });

  testWidgets('a bus Loopd does not know shows its seat with no plan', (tester) async {
    await pump(tester, [
      opened(bus(operator: 'Other Travels', travelClass: 'A/C Volvo (2+2)', seat: '12', reference: 'AB-1234')),
    ]);
    expect(plans, findsNothing);
    expect(find.text('Your seat'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('A/C Volvo (2+2)'), findsOneWidget);
  });

  testWidgets('long names, two seats and large text stay inside the ticket', (tester) async {
    final trip = bus(
      from: 'TIRUCHIRAPPALLI',
      to: 'CHENNAI-KILAMBAKKAM-KCBT',
      travelClass: 'NON AC LOWER BERTH SEATER',
      seat: '4LB, 5LB',
      extras: const TicketExtras(vehicle: 'TN00N0000', conductorPhone: '9000000001', platform: '4'),
    );
    await pump(tester, [BusPass(trip: trip, now: now), opened(trip)], width: 360, text: 1.3);
    expect(tester.takeException(), isNull);
    expect(find.text('Your seats'), findsOneWidget);
    expect(plans, findsOneWidget);
  });

  testWidgets('the fronts and the plans', tags: 'golden', (tester) async {
    await pump(tester, [
      BusPass(trip: bus(), now: now),
      BusPass(
        trip: bus(travelClass: 'AC VOLVO SEMI SLEEPER', seat: '25'),
        now: now,
      ),
      BusPass(
        trip: bus(travelClass: null, seat: '14', operator: null),
        now: now,
      ),
      opened(
        bus(
          extras: const TicketExtras(vehicle: 'TN00N0000', conductorPhone: '9000000001', platform: '4'),
        ),
      ),
      for (final (plan, seat) in [
        (BusPlan.ultraDeluxe, '14'),
        (BusPlan.volvo, '25'),
        (BusPlan.deluxe32, '22'),
        (BusPlan.sleeperSeater, '12'),
        (BusPlan.lowerBerthSeater, '2LB'),
      ])
        CustomPaint(size: const Size.fromHeight(104), painter: BusPlanPainter(plan, [seat])),
    ]);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/bus_tickets_dark.png'));
  });
}
