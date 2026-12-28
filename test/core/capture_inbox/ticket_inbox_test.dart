import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/ticket_inbox.dart';
import 'package:loopd/core/capture_inbox/ticket_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';

/// Ticket SMS in the Review Inbox (proposal section 7, mockups T4 and T5).
/// Every message, number and code is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TravelEngine travel;
  late TicketInbox tickets;
  late CaptureInboxEngine inbox;

  final now = DateTime(2026, 11, 14, 20, 5);

  IncomingSms sms(String address, String body) => IncomingSms(address: address, body: body, receivedAt: now);

  final train = sms(
    'VM-IRSMSA-S',
    'PNR-4300000003\nTrn:12653\nDt:19-11-26 Dep.Time-23:30 Hrs.\nFrm MS to TPJ\nCls:SL\nP1-S7,80\nChart Not Prepared',
  );
  final waitlisted = sms(
    'AD-IRSMSA-S',
    'PNR-4400000004 Trn:16127 Dt:21-11-26 Dep.Time-06:05 Hrs. Frm MAS to CBE Cls:3A P1-WL 9',
  );
  final bus = sms(
    'AX-SETCTN-S',
    '* TNSTC * PNR:T00000005, DOJ:21/11/2026, Conductor Mobile No: 9000000015, Vehicle No:TN00AA0005, '
        'Route No:700A,Platform No:3.',
  );

  // The bus operator's booking message (9 Dec 2026), for the same PNR.
  const bookingText =
      'TNSTC Corporation:SETC, PNR NO.:T00000005, Passenger Name: Asha K From:TRICHY To CHENNAI, '
      'Trip Code:2100TRICHLB, Journey Date:21/11/2026, Time:21:00, Seat No.:5LB .Class:NON AC LOWER BERTH SEATER, '
      'Boarding at:TRICHY CBS. Please carry your photo ID during journey.';
  final booking = sms('VM-SETCTN-S', bookingText);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    travel = TravelEngine(db, clock: () => now);
    tickets = TicketInbox(db, travel, clock: () => now);
    inbox = CaptureInboxEngine(db, LedgerEngine(db));
  });
  tearDown(() => db.close());

  test('a railway ticket SMS waits in the Review Inbox, and nothing is saved to Tickets', () async {
    expect(await tickets.ingest([train]), 1);
    final view = await inbox.view();
    expect(view.count, 1);
    expect(view.isEmpty, isFalse);
    final draft = view.tickets.single;
    expect(draft.kind, TripKind.train);
    expect(draft.reference, '4300000003');
    expect(draft.number, '12653');
    expect((draft.from, draft.to), ('MS', 'TPJ'));
    expect(draft.departsAt, DateTime(2026, 11, 19, 23, 30));
    expect((draft.coach, draft.seat, draft.berth, draft.travelClass), ('S7', '80', null, 'SL'));
    expect(draft.extras.chartPrepared, isFalse);
    expect(draft.isMissing, isFalse);
    expect(await travel.watchTrips().first, isEmpty);
  });

  test('the same SMS is read once, and a payment-like or other SMS is not a ticket', () async {
    expect(await tickets.ingest([train, train]), 1);
    expect(await tickets.ingest([train]), 0);
    expect(await tickets.ingest([sms('VM-HDFCBK-S', 'Your OTP is 000000')]), 0);
    expect((await tickets.pending()).length, 1);
  });

  test('a waitlisted passenger keeps their status', () async {
    await tickets.ingest([waitlisted]);
    final draft = (await tickets.pending()).single;
    expect(draft.coach, isNull);
    expect(draft.seatStatus, 'WL 9');
  });

  test('a ticket for a day already over is skipped', () async {
    final late = TicketInbox(db, travel, clock: () => DateTime(2026, 11, 20, 9));
    expect(await late.ingest([train]), 0);
    expect(await late.pending(), isEmpty);
  });

  test('Save ticket saves it through Travel, with what the SMS adds, and it leaves the inbox', () async {
    await tickets.ingest([train]);
    final draft = (await tickets.pending()).single;
    final id = await tickets.save(
      draft.id,
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60 + 30,
        number: '12653',
        reference: '4300000003',
      ),
    );
    final saved = (await travel.trip(id))!;
    expect(saved.reference, '4300000003');
    expect(saved.extras.chartPrepared, isFalse);
    expect((await inbox.view()).tickets, isEmpty);
    expect(await tickets.draft(draft.id), isNull);
    // Saving it twice is refused.
    expect(
      () => tickets.save(draft.id, TripInput(kind: TripKind.train, planned: false, from: 'A', to: 'B', date: now)),
      throwsA(isA<TravelException>()),
    );
  });

  test('a ticket SMS for a saved PNR changes that ticket instead of adding one', () async {
    final id = await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60,
        reference: '4300000003',
      ),
    );
    await tickets.ingest([train]);
    final draft = (await tickets.pending()).single;
    expect((await tickets.savedFor(draft))?.id, id);
    await tickets.save(
      draft.id,
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60 + 30,
        coach: 'S7',
        reference: '4300000003',
      ),
      tripId: id,
    );
    final trips = await travel.watchTrips().first;
    expect(trips.single.id, id);
    expect(trips.single.departMinute, 23 * 60 + 30);
    expect(trips.single.coach, 'S7');
  });

  test('Delete takes it out of the inbox, and Undo puts it back', () async {
    await tickets.ingest([train]);
    final draft = (await tickets.pending()).single;
    await tickets.delete(draft.id);
    expect((await inbox.view()).tickets, isEmpty);
    await tickets.restore(draft.id);
    expect((await inbox.view()).tickets.single.id, draft.id);
    // A deleted message is not read again.
    await tickets.delete(draft.id);
    expect(await tickets.ingest([train]), 0);
  });

  test("a bus's journey-day SMS is added to its saved ticket without review", () async {
    final id = await travel.add(
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: DateTime(2026, 11, 21),
        departMinute: 21 * 60,
        operator: 'TNSTC',
        seat: '14',
        reference: 't00000005',
      ),
    );
    expect(await tickets.ingest([bus]), 0);
    expect((await inbox.view()).isEmpty, isTrue);
    final saved = (await travel.trip(id))!;
    expect(saved.extras.vehicle, 'TN00AA0005');
    expect(saved.extras.conductorPhone, '9000000015');
    expect(saved.extras.platform, '3');
    // The route was not typed in, so the SMS gives it; nothing else changes.
    expect(saved.number, '700A');
    expect((saved.from, saved.departMinute, saved.seat), ('Trichy', 21 * 60, '14'));
    // Read again later, it changes nothing.
    expect(await tickets.ingest([bus]), 0);
  });

  test('a later SMS updates only what it says, and Undo of a delete keeps it', () async {
    final id = await travel.add(
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: DateTime(2026, 11, 21),
        departMinute: 21 * 60,
        number: '800B',
        reference: 'T00000005',
      ),
    );
    await tickets.ingest([bus]);
    await tickets.ingest([
      sms(
        'VM-SETCTN-S',
        '* TNSTC * PNR:T00000005, DOJ:21/11/2026, Conductor Mobile No: 9000000016, Vehicle No:TN00AA0005, '
            'Route No:700A,Platform No:.',
      ),
    ]);
    final saved = (await travel.trip(id))!;
    expect(saved.extras.conductorPhone, '9000000016');
    expect(saved.extras.platform, '3');
    // A route typed in is kept.
    expect(saved.number, '800B');

    final gone = await travel.delete(id);
    await travel.restore(gone);
    expect((await travel.trip(id))!.extras, saved.extras);
  });

  test('a bus SMS with no saved ticket waits, missing its places and time', () async {
    expect(await tickets.ingest([bus]), 1);
    final draft = (await inbox.view()).tickets.single;
    expect(draft.kind, TripKind.bus);
    expect((draft.operator, draft.number), ('TNSTC', '700A'));
    expect(draft.date, DateTime(2026, 11, 21));
    expect(draft.isMissing, isTrue);
    expect(draft.extras.vehicle, 'TN00AA0005');
  });

  test('editing a ticket keeps what the SMS added', () async {
    final id = await travel.add(
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: DateTime(2026, 11, 21),
        departMinute: 21 * 60,
        reference: 'T00000005',
      ),
    );
    await tickets.ingest([bus]);
    await travel.edit(
      id,
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: DateTime(2026, 11, 21),
        departMinute: 22 * 60,
        reference: 'T00000005',
      ),
    );
    expect((await travel.trip(id))!.extras.vehicle, 'TN00AA0005');
  });

  test('the inbox stream hears new tickets', () async {
    final views = inbox.watchView().map((view) => view.tickets.length);
    final seen = expectLater(views, emitsThrough(1));
    await tickets.ingest([train]);
    await seen;
  });

  group('the bus booking message (owner, 9 Dec 2026)', () {
    test('waits in the inbox with its places, day, time and seat', () async {
      expect(await tickets.ingest([booking]), 1);
      final draft = (await inbox.view()).tickets.single;
      expect((draft.kind, draft.operator, draft.reference), (TripKind.bus, 'TNSTC', 'T00000005'));
      expect((draft.from, draft.to), ('TRICHY', 'CHENNAI'));
      expect(draft.departsAt, DateTime(2026, 11, 21, 21));
      expect(draft.seat, '5LB');
      expect(draft.isMissing, isFalse);
      expect(draft.extras.conductorPhone, isNull);
    });

    test('the journey-day SMS joins the booking still waiting, instead of a second card', () async {
      await tickets.ingest([booking]);
      expect(await tickets.ingest([bus]), 0);
      final draft = (await inbox.view()).tickets.single;
      expect(draft.extras.conductorPhone, '9000000015');
      expect(draft.extras.vehicle, 'TN00AA0005');
      expect(draft.extras.platform, '3');
      expect(draft.number, '700A');
      expect(draft.seat, '5LB', reason: 'what the booking said stays');
      // Saved, the ticket has the conductor.
      final id = await tickets.save(
        draft.id,
        TripInput(
          kind: TripKind.bus,
          planned: false,
          from: 'Trichy',
          to: 'Chennai',
          date: DateTime(2026, 11, 21),
          departMinute: 21 * 60,
          operator: 'TNSTC',
          seat: '5LB',
          reference: 'T00000005',
        ),
      );
      final saved = (await travel.trip(id))!;
      expect(saved.extras.conductorPhone, '9000000015');
      expect(saved.number, '700A');
      // Read again, it changes nothing.
      expect(await tickets.ingest([bus]), 0);
      expect((await inbox.view()).tickets, isEmpty);
    });
  });

  group('a pasted ticket (owner, 9 Dec 2026)', () {
    test('is read without saving, then added to the inbox once', () async {
      final read = (await tickets.readPasted(bookingText))!;
      expect(read.status, PastedTicketStatus.found);
      expect((read.draft.from, read.draft.seat, read.draft.senderCode), ('TRICHY', '5LB', null));
      expect(read.joins, isNull);
      expect((await inbox.view()).tickets, isEmpty, reason: 'reading saves nothing');

      expect(await tickets.addPasted(bookingText), TicketPasteOutcome.waiting);
      final draft = (await inbox.view()).tickets.single;
      expect(draft.senderCode, isNull);
      expect(draft.reference, 'T00000005');

      expect((await tickets.readPasted(bookingText))!.status, PastedTicketStatus.already);
      expect(await tickets.addPasted(bookingText), TicketPasteOutcome.none);
      expect((await inbox.view()).tickets, hasLength(1));
    });

    test('a message that came by SMS is already in Loopd', () async {
      await tickets.ingest([booking]);
      expect((await tickets.readPasted(bookingText))!.status, PastedTicketStatus.already);
    });

    test('a pasted journey-day message adds the conductor to the saved ticket', () async {
      final id = await travel.add(
        TripInput(
          kind: TripKind.bus,
          planned: false,
          from: 'Trichy',
          to: 'Chennai',
          date: DateTime(2026, 11, 21),
          departMinute: 21 * 60,
          reference: 'T00000005',
        ),
      );
      final read = (await tickets.readPasted(bus.body))!;
      expect(read.status, PastedTicketStatus.found);
      expect(read.joins?.id, id);
      expect(await tickets.addPasted(bus.body), TicketPasteOutcome.added);
      expect((await travel.trip(id))!.extras.conductorPhone, '9000000015');
      expect((await inbox.view()).tickets, isEmpty);
    });

    test('a journey already over is not added, and other text is not a ticket', () async {
      const over =
          'TNSTC Corporation:SETC, PNR NO.:T00000006, From:TRICHY To CHENNAI, Journey Date:10/11/2026, '
          'Time:21:00, Seat No.:5LB';
      expect((await tickets.readPasted(over))!.status, PastedTicketStatus.over);
      expect(await tickets.addPasted(over), TicketPasteOutcome.none);
      expect(await tickets.readPasted('Your OTP is 4821'), isNull);
      expect(await tickets.readPasted('  '), isNull);
    });
  });
}
