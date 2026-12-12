import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/background/background_job.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/wellbeing/usage_days_dao.dart';
import 'package:loopd/core/wellbeing/wellbeing_daily_job.dart';
import 'package:loopd/core/wellbeing/wellbeing_engine.dart';

import '../../support/fake_usage_platform.dart';

/// Screen time's saved days (Phase 9, part 2): each finished day is saved
/// once, today never, and a saved day takes the place of Android's.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakeUsagePlatform platform;
  late WellbeingEngine engine;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    platform = FakeUsagePlatform();
    engine = WellbeingEngine(db, platform);
  });

  tearDown(() => db.close());

  Future<List<String>> savedDays() async => [for (final d in await UsageDaysDao(db).daysFrom('')) d.day];

  test('reading saves the finished days, never today, and shows the same figures', () async {
    final data = (await engine.read(mockupNow))!;
    final days = await savedDays();
    expect(days, hasLength(13));
    expect(days.first, '2026-11-29');
    expect(days.last, '2026-12-11');
    expect(data.today.total.inMinutes, 192);
    expect(data.knownDays, 7);
    expect(data.changeOnLastWeek, -9);
    expect(data.appsThisWeek.first.packageName, 'test.video');
  });

  test('a saved day stays after Android forgets it', () async {
    await engine.read(mockupNow);
    // Android now keeps only the last three days.
    platform.report = mockupReport(firstDay: DateTime(2026, 12, 10));
    final data = (await engine.read(mockupNow))!;
    expect(data.knownDays, 7);
    expect([for (final d in data.lastSeven) d.total.inMinutes], [210, 245, 230, 290, 205, 220, 192]);
    // The hours were saved too: the comparison cuts last week's Saturday at
    // 8:00.
    expect(data.changeOnLastWeek, -9);
    final morning = (await engine.read(DateTime(2026, 12, 12, 8)))!;
    expect(morning.changeOnLastWeek, 4);
  });

  test('a saved day never changes', () async {
    await engine.read(mockupNow);
    final changed = mockupReport();
    changed.days[12] = UsageDayReport(
      dayStart: changed.days[12].dayStart,
      hourMillis: List.filled(24, 60000),
      unlocks: 1,
      apps: const [],
    );
    platform.report = changed;
    final data = (await engine.read(mockupNow))!;
    expect(data.days[12].total.inMinutes, 220);
    expect(data.days[12].unlocks, 100);
  });

  test('days without figures are not saved', () async {
    platform.report = mockupReport(firstDay: DateTime(2026, 12, 10));
    final data = (await engine.read(mockupNow))!;
    expect(await savedDays(), ['2026-12-10', '2026-12-11']);
    expect(data.knownDays, 3);
    expect(data.changeOnLastWeek, isNull);
  });

  test('with usage access off nothing is read or saved', () async {
    platform.access = false;
    expect(await engine.read(mockupNow), isNull);
    expect(await engine.catchUp(mockupNow), isNull);
    expect(platform.reads, 0);
    expect(await savedDays(), isEmpty);
  });

  group('catching up', () {
    test('the first time reads all Android keeps, then nothing more that day', () async {
      expect(await engine.catchUp(mockupNow), 13);
      expect(platform.readDays, [WellbeingEngine.mostDays]);
      expect(await engine.catchUp(mockupNow), 0);
      expect(platform.readDays, hasLength(1));
    });

    test('reads only the days since the newest saved one', () async {
      await engine.catchUp(mockupNow);
      // Two days later, in a new process.
      final later = WellbeingEngine(db, platform);
      expect(await later.catchUp(DateTime(2026, 12, 14, 9)), 1);
      expect(platform.readDays.last, 3);
      expect((await savedDays()).last, '2026-12-12');
    });

    test('does not read again while yesterday is saved', () async {
      await engine.catchUp(mockupNow);
      final later = WellbeingEngine(db, platform);
      expect(await later.catchUp(DateTime(2026, 12, 12, 9)), 0);
      expect(platform.readDays, hasLength(1));
    });
  });

  group('the daily job', () {
    test('saves the finished days', () async {
      final job = WellbeingDailyJob(engine, clock: () => mockupNow);
      final result = await job.run(JobRun(runId: 'r1', attempt: 0));
      expect(result.outcome, JobOutcome.done);
      expect(result.detail, 'saved=13');
      expect(await savedDays(), hasLength(13));
    });

    test('does nothing while usage access is off', () async {
      platform.access = false;
      final result = await WellbeingDailyJob(engine, clock: () => mockupNow).run(JobRun(runId: 'r1', attempt: 0));
      expect(result.outcome, JobOutcome.done);
      expect(result.detail, 'access=off');
    });
  });
}
