import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/reminders/journey_reminders.dart';
import 'package:loopd/core/shows/show_types.dart';
import 'package:loopd/core/shows/shows_engine.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';

import '../../support/fake_journey_platform.dart';
import '../../support/show_email.dart';

/// The two journey notifications' schedule (proposal section 7, mockup T8).
/// Every place, number and reference is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 9);

  Trip train({String id = 't1', bool planned = false, int? minute = 23 * 60 + 30}) => Trip(
    id: id,
    kind: TripKind.train,
    planned: planned,
    from: 'MS',
    to: 'TPJ',
    date: DateTime(2026, 11, 19),
    departMinute: planned ? null : minute,
    number: '12653',
    travelClass: 'SL',
    coach: 'S7',
    berth: 'UB',
    seat: '12',
    reference: '4100000001',
  );

  Trip bus() => Trip(
    id: 'b1',
    kind: TripKind.bus,
    planned: false,
    from: 'Trichy',
    to: 'Chennai',
    date: DateTime(2026, 11, 21),
    departMinute: 21 * 60 + 30,
    number: '700A',
    operator: 'TNSTC',
    seat: '14',
    reference: 'T00000000',
  );

  group('ticketTime', () {
    test('the ticket comes 15 minutes before; there is no reminder 2 hours before (owner, 12 Dec 2026)', () {
      expect(ticketTime(train(), exact: true), DateTime(2026, 11, 19, 23, 15));
    });

    test('without exact alarms it comes 10 minutes earlier', () {
      expect(ticketTime(train(), exact: false), DateTime(2026, 11, 19, 23, 5));
    });

    test('a trip just after midnight', () {
      expect(ticketTime(train(minute: 30), exact: true), DateTime(2026, 11, 19, 0, 15));
    });

    test('a planned trip has none', () {
      expect(ticketTime(train(planned: true), exact: true), isNull);
    });
  });

  group('journeyNotices', () {
    test('a train shows its number, route, day and class, then coach, berth and PNR', () {
      final notice = journeyNotices([train()]).single;
      expect(notice.tripId, 't1');
      expect(notice.train, isTrue);
      expect(notice.date, '2026-11-19');
      expect(notice.departMinute, 23 * 60 + 30);
      expect(notice.departText, '23:30');
      expect(notice.kicker, 'TRAIN 12653');
      expect(notice.route, 'MS → TPJ · 23:30');
      expect(notice.detail, 'Thu 19 Nov · SL');
      // Two cells at most: the seat comes before the berth.
      expect([for (final cell in notice.cells) '${cell.label} ${cell.value}'], ['Coach S7', 'Seat 12']);
      expect('${notice.reference?.label} ${notice.reference?.value}', 'PNR 4100000001');
    });

    test('a bus shows its operator and route number, and its seat and ticket', () {
      final notice = journeyNotices([bus()]).single;
      expect(notice.train, isFalse);
      expect(notice.kicker, 'BUS · TNSTC 700A');
      expect(notice.route, 'Trichy → Chennai · 21:30');
      expect(notice.detail, 'Sat 21 Nov');
      expect([for (final cell in notice.cells) '${cell.label} ${cell.value}'], ['Seat 14']);
      expect('${notice.reference?.label} ${notice.reference?.value}', 'Ticket T00000000');
    });

    test('only what is known is shown', () {
      final bare = Trip(
        id: 'x',
        kind: TripKind.bus,
        planned: false,
        from: 'A',
        to: 'B',
        date: DateTime(2026, 11, 21),
        departMinute: 6 * 60 + 5,
      );
      final notice = journeyNotices([bare]).single;
      expect(notice.kicker, 'BUS');
      expect(notice.route, 'A → B · 06:05');
      expect(notice.cells, isEmpty);
      expect(notice.reference, isNull);
    });

    test('a planned trip has none', () {
      expect(journeyNotices([train(planned: true), bus()]).map((notice) => notice.tripId), ['b1']);
    });

    test('a bus has Call conductor once its travel-day SMS has come; a train never', () {
      expect(journeyNotices([bus()]).single.conductor, isNull);
      final before = journeyNotices([bus()]).single.version;
      final withSms = Trip(
        id: 'b1',
        kind: TripKind.bus,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: DateTime(2026, 11, 21),
        departMinute: 21 * 60 + 30,
        number: '700A',
        operator: 'TNSTC',
        seat: '14',
        reference: 'T00000000',
        extras: const TicketExtras(conductorPhone: '9000000001', vehicle: 'TN00N0000'),
      );
      final notice = journeyNotices([withSms]).single;
      expect(notice.conductor, '9000000001');
      expect(notice.version, isNot(before));
    });

    test('the version changes with anything shown, and only then', () {
      String version(Trip trip) => journeyNotices([trip]).single.version;
      final base = train();
      expect(version(train()), version(base));
      expect(version(train(minute: 23 * 60 + 40)), isNot(version(base)));
      final otherCoach = Trip(
        id: 't1',
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60 + 30,
        number: '12653',
        travelClass: 'SL',
        coach: 'S8',
        berth: 'UB',
        seat: '12',
        reference: '4100000001',
      );
      expect(version(otherCoach), isNot(version(base)));
    });
  });

  group('showNotices', () {
    ShowTicket show({
      ShowApp app = ShowApp.bookMyShow,
      List<String> seats = const ['F7', 'F8'],
      String? screen = 'SCREEN 4',
      String? seatClass = 'Gold',
    }) => ShowTicket(
      id: 's1',
      app: app,
      bookingId: 'TESTAA1',
      title: 'Moonlit Harbour',
      venue: 'Galaxy Cinemas, Lakeside Mall',
      day: DateTime(2026, 11, 21),
      startMinute: 19 * 60 + 30,
      screen: screen,
      seatClass: seatClass,
      seats: seats,
    );
    String cells(JourneyNotice notice) => [for (final cell in notice.cells) '${cell.label} ${cell.value}'].join(', ');

    test('a show has its app, movie, time and cinema, then screen, seats and class (29p)', () {
      final notice = showNotices([show()]).single;
      expect(notice.tripId, 's1');
      expect(notice.show, 'bookMyShow');
      expect(notice.train, isFalse);
      expect(notice.date, '2026-11-21');
      expect(notice.departMinute, 19 * 60 + 30);
      expect(notice.departText, '19:30');
      expect(notice.kicker, 'BOOKMYSHOW');
      expect(notice.route, 'Moonlit Harbour · 19:30');
      expect(notice.detail, 'Galaxy Cinemas, Lakeside Mall');
      expect(cells(notice), 'Screen 4, Seats F7, F8, Class Gold');
      expect(notice.reference, isNull);
      expect(notice.conductor, isNull);
    });

    test('District has its own name; more than two seats are counted; only what is known is shown', () {
      final district = showNotices([show(app: ShowApp.district)]).single;
      expect((district.show, district.kicker), ('district', 'DISTRICT'));
      expect(
        cells(
          showNotices([
            show(seats: ['C3', 'C4', 'C5']),
          ]).single,
        ),
        'Screen 4, Seats C3 +2, Class Gold',
      );
      expect(
        cells(
          showNotices([
            show(seats: ['C3'], screen: null, seatClass: null),
          ]).single,
        ),
        'Seat C3',
      );
      expect(showNotices([show()]).single.version, isNot(district.version));
    });
  });

  group('bookByNotices', () {
    Trip planned({
      TripKind kind = TripKind.train,
      TripQuota? quota = TripQuota.general,
      TatkalClass? tatkalClass,
      int? minute,
    }) {
      final usual = bookingRemindMinute(kind, quota: quota, tatkalClass: tatkalClass);
      return Trip(
        id: 'p1',
        kind: kind,
        planned: true,
        from: kind == TripKind.train ? 'MS' : 'Chennai',
        to: kind == TripKind.train ? 'MDU' : 'Coimbatore',
        date: DateTime(2026, 11, 21),
        bookBy: quota == TripQuota.tatkal ? DateTime(2026, 11, 20) : DateTime(2026, 11, 14),
        quota: kind == TripKind.train ? quota : null,
        tatkalClass: tatkalClass,
        remindMinute: minute ?? usual,
      );
    }

    String cells(BookByNotice notice) => [for (final cell in notice.cells) '${cell.label} ${cell.value}'].join(', ');

    test('a train booked General: Book today, at 8:00 am on its Book by day', () {
      final notice = bookByNotices([planned()]).single;
      expect(notice.tripId, 'p1');
      expect(notice.train, isTrue);
      expect(notice.date, '2026-11-14');
      expect(notice.minute, 8 * 60);
      expect(notice.kicker, 'PLANNED TRAIN · NO TICKET YET');
      expect(notice.headline, 'Book today');
      expect(notice.title, 'Book your train to MDU today');
      expect(notice.route, 'MS → MDU');
      expect(cells(notice), 'Travel Sat 21 Nov, Booking General, Opens 8:00 am');
    });

    test('Tatkal Non-AC: at 10:50, ten minutes before it opens, the day before travel', () {
      final notice = bookByNotices([planned(quota: TripQuota.tatkal, tatkalClass: TatkalClass.nonAc)]).single;
      expect(notice.date, '2026-11-20');
      expect(notice.minute, 10 * 60 + 50);
      expect(notice.title, 'Book your train to MDU at 11:00 am');
      expect(notice.kicker, 'TATKAL NON-AC · NO TICKET YET');
      expect(notice.headline, 'Opens 11:00 am');
      expect(cells(notice), 'Travel Sat 21 Nov, Booking Tatkal, Opens 11:00 am');
    });

    test('the alarm says what to book, and when it opens (43c)', () {
      final tatkal = bookByNotices([planned(quota: TripQuota.tatkal, tatkalClass: TatkalClass.nonAc)]).single;
      expect(tatkal.ask, 'Book your Tatkal ticket');
      expect(tatkal.about, 'MS to MDU, Non-AC');
      expect(tatkal.opens, 11 * 60);
      final bus = bookByNotices([planned(kind: TripKind.bus, quota: null)]).single;
      expect(bus.ask, 'Book your bus ticket');
      expect(bus.about, 'Chennai to Coimbatore');
      final bare = bookByNotices([
        Trip(
          id: 'p2',
          kind: TripKind.bus,
          planned: true,
          from: '',
          to: '',
          date: DateTime(2026, 11, 21),
          bookBy: DateTime(2026, 11, 14),
          remindMinute: 10 * 60,
        ),
      ]).single;
      expect(bare.about, isNull);
    });

    test('Tatkal at the time it opens: Book now', () {
      final notice = bookByNotices([planned(quota: TripQuota.tatkal, tatkalClass: TatkalClass.nonAc, minute: 11 * 60)])
          .single;
      expect(notice.kicker, 'TATKAL NON-AC · OPENS NOW');
      expect(notice.headline, 'Book now');
      expect(cells(notice), 'Travel Sat 21 Nov, Booking Tatkal, Opens 11:00 am');
    });

    test('Tatkal at a time picked with Remind me at is not "now"', () {
      final notice = bookByNotices([planned(quota: TripQuota.tatkal, tatkalClass: TatkalClass.ac, minute: 9 * 60)])
          .single;
      expect(notice.minute, 9 * 60);
      expect(notice.kicker, 'TATKAL AC · NO TICKET YET');
      expect(notice.headline, 'Book today');
      expect(cells(notice), 'Travel Sat 21 Nov, Booking Tatkal, Opens 10:00 am');
    });

    test('a bus: Book today at 10:00 am, with no booking', () {
      final notice = bookByNotices([planned(kind: TripKind.bus, quota: null)]).single;
      expect(notice.train, isFalse);
      expect(notice.minute, 10 * 60);
      expect(notice.kicker, 'PLANNED BUS · NO TICKET YET');
      expect(notice.route, 'Chennai → Coimbatore');
      expect(cells(notice), 'Travel Sat 21 Nov, Opens 10:00 am');
    });

    test('a ticket has none, and the version follows what is shown', () {
      expect(bookByNotices([train(), bus()]), isEmpty);
      final base = bookByNotices([planned()]).single.version;
      expect(bookByNotices([planned()]).single.version, base);
      expect(bookByNotices([planned(minute: 9 * 60)]).single.version, isNot(base));
    });
  });

  group('JourneyReminders', () {
    late AppDatabase db;
    late TravelEngine travel;
    late ShowsEngine shows;
    late FakeJourneyPlatform platform;
    late JourneyReminders reminders;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      travel = TravelEngine(db, clock: () => now);
      shows = ShowsEngine(db, clock: () => now);
      platform = FakeJourneyPlatform();
      reminders = JourneyReminders(platform, travel, shows);
    });
    tearDown(() async {
      await reminders.stop();
      await db.close();
    });

    TripInput ticket({String coach = 'S7'}) => TripInput(
      kind: TripKind.train,
      planned: false,
      from: 'MS',
      to: 'TPJ',
      date: DateTime(2026, 11, 19),
      departMinute: 23 * 60 + 30,
      coach: coach,
    );

    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

    List<String> ids(List<JourneyNotice> notices) => [for (final notice in notices) notice.tripId];

    test('sends every ticket at the start and whenever one changes', () async {
      final id = await travel.add(ticket());
      reminders.start();
      await settle();
      expect(platform.synced.map(ids), [
        [id],
      ]);

      await travel.edit(id, ticket(coach: 'S8'));
      await settle();
      expect(platform.synced, hasLength(2));
      expect(platform.synced.last.single.cells.first.value, 'S8');

      await travel.delete(id);
      await settle();
      expect(platform.synced.last, isEmpty);
    });

    test('a saved show goes with the tickets in one list, and leaves it when deleted', () async {
      final trip = await travel.add(ticket());
      reminders.start();
      await shows.ingest(showEmailOn(DateTime(2026, 11, 21)), receivedAt: now);
      await settle();
      expect(ids(platform.synced.last), [trip], reason: 'it still waits in the Review Inbox');
      final show = (await shows.pending()).single.id;

      await shows.setStatus(show, ShowStatus.saved);
      await settle();
      expect(ids(platform.synced.last), [trip, show]);

      await shows.setStatus(show, ShowStatus.deleted);
      await settle();
      expect(ids(platform.synced.last), [trip]);
    });

    test("sends every planned trip's Book by reminder, and none once it has its ticket", () async {
      final id = await travel.add(
        TripInput(kind: TripKind.train, planned: true, from: 'MS', to: 'MDU', date: DateTime(2026, 11, 21)),
      );
      reminders.start();
      await settle();
      expect(platform.bookBySynced.last.map((notice) => notice.tripId), [id]);
      expect(platform.synced.last, isEmpty);

      await travel.edit(id, ticket());
      await settle();
      expect(platform.bookBySynced.last, isEmpty);
      expect(ids(platform.synced.last), [id]);
    });

    test('sends nothing when nothing shown changed', () async {
      final id = await travel.add(ticket());
      reminders.start();
      await settle();
      await travel.setArrival(id, 5 * 60);
      await settle();
      expect(platform.synced, hasLength(1));
    });

    test('starting again does nothing, and nothing is sent where there are none', () async {
      reminders
        ..start()
        ..start();
      await settle();
      expect(platform.synced, hasLength(1));

      final elsewhere = FakeJourneyPlatform()..isAvailable = false;
      final none = JourneyReminders(elsewhere, travel, shows)..start();
      await settle();
      expect(elsewhere.synced, isEmpty);
      await none.stop();
    });
  });
}
