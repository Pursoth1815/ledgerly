import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/reminders/journey_reminders.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';

/// Trips (proposal section 7). Every place, number and reference is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TravelEngine travel;
  final now = DateTime(2026, 11, 15, 9);

  Matcher fails(TravelFailure failure) => throwsA(isA<TravelException>().having((e) => e.failure, 'failure', failure));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    travel = TravelEngine(db, clock: () => now);
  });
  tearDown(() => db.close());

  TripInput ticket({TripKind kind = TripKind.train, int? minute = 23 * 60 + 30, String from = 'ms', int day = 19}) =>
      TripInput(
        kind: kind,
        planned: false,
        from: from,
        to: ' tpj ',
        date: DateTime(2026, 11, day),
        departMinute: minute,
        number: '12653',
        travelClass: 'sl',
        coach: 's7',
        seat: '80',
        reference: '4100000001',
        bookBy: DateTime(2026, 11, 1),
        quota: TripQuota.tatkal,
      );

  TripInput planned({
    TripKind kind = TripKind.train,
    TripQuota? quota,
    TatkalClass? tatkalClass,
    DateTime? bookBy,
    int? remind,
  }) => TripInput(
    kind: kind,
    planned: true,
    from: 'MAS',
    to: 'CBE',
    date: DateTime(2026, 11, 27),
    departMinute: 600,
    bookBy: bookBy,
    quota: quota,
    tatkalClass: tatkalClass,
    remindMinute: remind,
  );

  group('a ticket', () {
    test('is saved tidied, without the planned fields', () async {
      final id = await travel.add(ticket());
      final trip = (await travel.trip(id))!;
      expect((trip.from, trip.to, trip.travelClass, trip.coach), ('MS', 'TPJ', 'SL', 'S7'));
      expect(trip.departsAt, DateTime(2026, 11, 19, 23, 30));
      expect((trip.bookBy, trip.quota, trip.remindMinute), (null, null, null));
    });

    test('keeps a bus stand as typed', () async {
      final id = await travel.add(ticket(kind: TripKind.bus, from: ' Trichy '));
      expect((await travel.trip(id))!.from, 'Trichy');
    });

    test("keeps a bus's operator and boarding point; a train's boarding comes only from its SMS", () async {
      TripInput withBoarding(TripKind kind) => TripInput(
        kind: kind,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: DateTime(2026, 11, 21),
        departMinute: 22 * 60,
        operator: ' SETC ',
        berth: 'ub',
        boardingPoint: ' Central bus stand, bay 4 ',
      );
      final bus = (await travel.trip(await travel.add(withBoarding(TripKind.bus))))!;
      expect((bus.operator, bus.boardingPoint, bus.berth), ('SETC', 'Central bus stand, bay 4', null));
      final trainId = await travel.add(withBoarding(TripKind.train));
      await travel.addExtras(trainId, const TicketExtras(boardingFrom: 'MSB'));
      final train = (await travel.trip(trainId))!;
      expect((train.operator, train.boardingPoint, train.berth, train.extras.boardingFrom), (null, null, 'UB', 'MSB'));
      // Saving the train again keeps what its SMS said.
      await travel.edit(trainId, withBoarding(TripKind.train));
      expect((await travel.trip(trainId))!.extras.boardingFrom, 'MSB');
    });

    test('needs a departure time', () async {
      await expectLater(travel.add(ticket(minute: null)), fails(TravelFailure.missingTime));
    });

    test('needs from and to', () async {
      await expectLater(travel.add(ticket(from: '  ')), fails(TravelFailure.missingPlace));
    });

    test('a planned trip needs neither: its route says what to book', () async {
      Future<(String, String)> saved(String from, String to, {TripQuota? quota, TripKind kind = TripKind.train}) async {
        final date = DateTime(2026, 11, 27);
        final id = await travel.add(TripInput(kind: kind, planned: true, from: from, to: to, date: date, quota: quota));
        final trip = (await travel.trip(id))!;
        return (trip.route, bookByNotices([trip]).single.title);
      }

      expect(await saved('', '', quota: TripQuota.tatkal), ('Tatkal ticket', 'Book your train at 10:00 am'));
      expect(await saved('', 'mdu'), ('To MDU', 'Book your train to MDU today'));
      expect(await saved('Chennai', '', kind: TripKind.bus), ('From Chennai', 'Book your bus today'));
      expect((await saved(' ms ', 'mdu')).$1, 'MS → MDU');
    });

    test('takes an arrival time, which can be cleared', () async {
      final id = await travel.add(ticket());
      expect((await travel.trip(id))!.arriveMinute, isNull);
      await travel.setArrival(id, 5 * 60 + 10);
      expect((await travel.trip(id))!.arriveMinute, 5 * 60 + 10);
      await travel.setArrival(id, null);
      expect((await travel.trip(id))!.arriveMinute, isNull);
      await expectLater(travel.setArrival('gone', 60), fails(TravelFailure.notFound));
    });
  });

  group('a planned trip', () {
    test('drops its time, and reminds when booking opens', () async {
      final train = (await travel.trip(await travel.add(planned(bookBy: DateTime(2026, 11, 20)))))!;
      expect((train.departMinute, train.bookBy, train.quota), (null, DateTime(2026, 11, 20), TripQuota.general));
      expect(train.remindMinute, 8 * 60);
      final bus = (await travel.trip(await travel.add(planned(kind: TripKind.bus))))!;
      expect((bus.quota, bus.remindMinute), (null, 10 * 60));
    });

    test('with Tatkal is booked the day before, and reminds 10 minutes before AC and Non-AC open', () async {
      final ac = (await travel.trip(
        await travel.add(planned(quota: TripQuota.tatkal, bookBy: DateTime(2026, 11, 2))),
      ))!;
      expect((ac.bookBy, ac.tatkalClass, ac.remindMinute), (DateTime(2026, 11, 26), TatkalClass.ac, 9 * 60 + 50));
      final nonAc = (await travel.trip(
        await travel.add(planned(quota: TripQuota.tatkal, tatkalClass: TatkalClass.nonAc)),
      ))!;
      expect(nonAc.remindMinute, 10 * 60 + 50);
    });

    test('keeps a reminder time the owner picked', () async {
      final trip = (await travel.trip(await travel.add(planned(remind: 7 * 60 + 30))))!;
      expect(trip.remindMinute, 7 * 60 + 30);
    });

    test('cannot be booked after it leaves', () async {
      await expectLater(travel.add(planned(bookBy: DateTime(2026, 11, 28))), fails(TravelFailure.bookByAfterTravel));
    });

    test('becomes a ticket in its place', () async {
      final id = await travel.add(planned(quota: TripQuota.tatkal));
      await travel.edit(id, ticket(day: 27));
      final trip = (await travel.trip(id))!;
      expect((trip.planned, trip.departMinute, trip.bookBy, trip.quota), (false, 23 * 60 + 30, null, null));
      expect(await travel.watchTrips().first, hasLength(1));
    });
  });

  test('a ticket keeps its file; a planned trip and a removed file drop it', () async {
    const file = TicketFile(id: 'f1', kind: TicketFileKind.pdf, pages: 2);
    final id = await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 600,
        file: file,
      ),
    );
    expect((await travel.trip(id))!.file, file);
    final plannedId = await travel.add(
      TripInput(kind: TripKind.train, planned: true, from: 'MAS', to: 'CBE', date: DateTime(2026, 11, 27), file: file),
    );
    expect((await travel.trip(plannedId))!.file, isNull);
    expect(await travel.fileIds(), {'f1'});
    await travel.edit(id, ticket());
    expect((await travel.trip(id))!.file, isNull);
    expect(await travel.fileIds(), isEmpty);
  });

  test('a deleted trip comes back with Undo', () async {
    final id = await travel.add(ticket());
    final gone = await travel.delete(id);
    expect(await travel.trip(id), isNull);
    await travel.restore(gone);
    expect((await travel.trip(id))!.reference, '4100000001');
    await expectLater(travel.edit('missing', ticket()), fails(TravelFailure.notFound));
  });

  group('the Tickets list', () {
    Trip trip(String id, {int day = 19, int? minute}) => Trip(
      id: id,
      kind: TripKind.train,
      planned: minute == null,
      from: 'MS',
      to: 'TPJ',
      date: DateTime(2026, 11, day),
      departMinute: minute,
    );

    test('shows what is to come soonest first, and what is over newest first', () {
      final lists = splitTrips([
        trip('later', day: 27),
        trip('left', day: 15, minute: 8 * 60),
        trip('tonight', day: 15, minute: 21 * 60),
        trip('planned today', day: 15),
        trip('last week', day: 8, minute: 600),
      ], now);
      expect([for (final t in lists.upcoming) t.id], ['planned today', 'tonight', 'later']);
      expect([for (final t in lists.earlier) t.id], ['left', 'last week']);
    });
  });

  group('the book-by day offered', () {
    test('is a week before travel, but never before today', () {
      final today = DateTime(2026, 11, 15);
      expect(defaultBookBy(DateTime(2026, 11, 27), today), DateTime(2026, 11, 20));
      expect(defaultBookBy(DateTime(2026, 11, 18), today), today);
      expect(tatkalBookBy(DateTime(2026, 12, 1)), DateTime(2026, 11, 30));
    });
  });
}
