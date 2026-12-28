import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/features/tickets/tickets.dart';

import '../../support/fake_ticket_files.dart';
import '../../support/pump_loopd_app.dart';

/// A ticket PDF shared into Loopd fills the trip sheet (Phase 11, part 1;
/// mockups T10 to T12). The text is what Android's PDF reader gives, in the
/// IRCTC and SETC layouts; every name, number and place is made up.
void main() {
  const pdf = SharedStoredFile(id: 'f2', isPdf: true, pages: 2, bytes: 210000, name: 'ticket.pdf');

  const irctc = '''
Electronic Reservation Slip (ERS)-Normal User
Booked from To
CHENNAI EGMORE (MS) CHENNAI EGMORE (MS) TIRUCHCHIRAPALI (TPJ)
Start Date* 19-Jan-2030 Departure* 23:30 19-Jan-2030 Arrival* 05:10 20-Jan-2030
PNR Train No./Name Class
4100000001 12653/ROCKFORT EXP SLEEPER CLASS (SL)
Passenger Details
# Name Age Gender Booking Status Current Status
1. ASHA KUMAR 34 F CNF/S7/80/UPPER CNF/S7/80/UPPER
''';

  const setc = '''
E-Ticket/Reservation Voucher
Corporation : SETC PNR Number : T00000000
Date of Journey : 21/01/2030 Route No : 852UD
Service Start Place : TRICHY Service End Place : CHENNAI
Service Start Time : 21:30:00 Hrs.
Passenger Start Point : TRICHY Passenger End Point : CHENNAI
Passenger Pickup Point : CENTRAL BUS STAND BAY 4 Passenger Pickup Time : 21/01/2030 22:00
Seat No/s : 5LB
Passenger Information
''';

  /// The app with [text] as the shared PDF's text, opened as a ticket.
  Future<AppDatabase> open(WidgetTester tester, String text, {TripInput? saved}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final files = FakeTicketFiles()
      ..shared = (file: pdf, failure: null)
      ..texts['f2'] = text;
    final database = await pumpLoopdApp(
      tester,
      files: files,
      seed: (database) async {
        if (saved != null) await TravelEngine(database).add(saved);
      },
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ticket'));
    await tester.pumpAndSettle();
    return database;
  }

  String field(WidgetTester tester, Key key) => tester
      .widget<EditableText>(find.descendant(of: find.byKey(key), matching: find.byType(EditableText), matchRoot: true))
      .controller
      .text;

  Future<void> save(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('an IRCTC PDF fills a train ticket: seat number and berth apart; saved only on Save', (tester) async {
    final database = await open(tester, irctc);
    expect(find.text('Check this ticket'), findsOneWidget);
    expect(find.text('From the ticket PDF · nothing is saved until you tap Save'), findsOneWidget);
    expect(find.text('Filled in from the PDF'), findsOneWidget);
    expect(find.text('Planned, no ticket yet'), findsNothing);
    expect(field(tester, TripSheet.fromKey), 'MS');
    expect(field(tester, TripSheet.numberKey), '12653');
    expect(field(tester, TripSheet.classKey), 'SL');
    expect(field(tester, TripSheet.coachKey), 'S7');
    expect(field(tester, TripSheet.seatKey), '80');
    expect(field(tester, TripSheet.berthKey), 'UB');
    expect(field(tester, TripSheet.referenceKey), '4100000001');
    expect(await database.select(database.trips).get(), isEmpty);

    await save(tester, 'Save ticket');
    final trip = (await TravelEngine(database).trips()).single;
    expect((trip.kind, trip.from, trip.to, trip.date), (TripKind.train, 'MS', 'TPJ', DateTime(2030, 1, 19)));
    expect((trip.departMinute, trip.arriveMinute), (23 * 60 + 30, 5 * 60 + 10));
    expect((trip.coach, trip.seat, trip.berth, trip.reference), ('S7', '80', 'UB', '4100000001'));
    expect(trip.file?.id, 'f2');
  });

  testWidgets('a SETC PDF fills a bus ticket with its operator and boarding point', (tester) async {
    final database = await open(tester, setc);
    expect(field(tester, TripSheet.operatorKey), 'SETC');
    expect(field(tester, TripSheet.boardingKey), 'CENTRAL BUS STAND BAY 4');
    expect(field(tester, TripSheet.seatKey), '5LB');
    await save(tester, 'Save ticket');
    final trip = (await TravelEngine(database).trips()).single;
    expect((trip.kind, trip.operator, trip.boardingPoint), (TripKind.bus, 'SETC', 'CENTRAL BUS STAND BAY 4'));
    expect((trip.reference, trip.departMinute), ('T00000000', 22 * 60));
  });

  testWidgets('a ticket already saved with its PNR gets the PDF, and only what it was missing', (tester) async {
    final database = await open(
      tester,
      irctc,
      saved: TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2030, 1, 19),
        departMinute: 23 * 60 + 30,
        seat: '12',
        reference: '4100000001',
      ),
    );
    expect(find.text('This ticket is already saved'), findsOneWidget);
    expect(field(tester, TripSheet.seatKey), '12');
    expect(field(tester, TripSheet.coachKey), 'S7');
    await save(tester, 'Add the PDF to this ticket');
    final trip = (await TravelEngine(database).trips()).single;
    expect((trip.coach, trip.seat, trip.berth, trip.number), ('S7', '12', 'UB', '12653'));
    expect(trip.file?.id, 'f2');
  });

  testWidgets('a PDF with no text it can read says so and stays attached', (tester) async {
    final database = await open(tester, '');
    expect(find.text('Couldn’t read this PDF'), findsOneWidget);
    expect(find.text('Add trip'), findsOneWidget);
    expect(field(tester, TripSheet.fromKey), isEmpty);
    expect(await database.select(database.trips).get(), isEmpty);
  });
}
