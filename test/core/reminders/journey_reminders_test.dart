import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/reminders/journey_reminders.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';

import '../../support/fake_journey_platform.dart';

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
    berth: '80',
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

  group('journeyTimes', () {
    test('the reminder comes 2 hours before and the ticket 15 minutes before', () {
      final times = journeyTimes(train(), exact: true)!;
      expect(times.reminder, DateTime(2026, 11, 19, 21, 30));
      expect(times.ticket, DateTime(2026, 11, 19, 23, 15));
    });

    test('without exact alarms both come 10 minutes earlier', () {
      final times = journeyTimes(train(), exact: false)!;
      expect(times.reminder, DateTime(2026, 11, 19, 21, 20));
      expect(times.ticket, DateTime(2026, 11, 19, 23, 5));
    });

    test('a trip just after midnight is reminded the evening before', () {
      final times = journeyTimes(train(minute: 30), exact: true)!;
      expect(times.reminder, DateTime(2026, 11, 18, 22, 30));
      expect(times.ticket, DateTime(2026, 11, 19, 0, 15));
    });

    test('a planned trip has none', () {
      expect(journeyTimes(train(planned: true), exact: true), isNull);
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
      // Two cells at most: the berth comes before the seat.
      expect([for (final cell in notice.cells) '${cell.label} ${cell.value}'], ['Coach S7', 'Berth 80']);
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
        berth: '80',
        seat: '12',
        reference: '4100000001',
      );
      expect(version(otherCoach), isNot(version(base)));
    });
  });

  group('JourneyReminders', () {
    late AppDatabase db;
    late TravelEngine travel;
    late FakeJourneyPlatform platform;
    late JourneyReminders reminders;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      travel = TravelEngine(db, clock: () => now);
      platform = FakeJourneyPlatform();
      reminders = JourneyReminders(platform, travel);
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
      final none = JourneyReminders(elsewhere, travel)..start();
      await settle();
      expect(elsewhere.synced, isEmpty);
      await none.stop();
    });
  });
}
