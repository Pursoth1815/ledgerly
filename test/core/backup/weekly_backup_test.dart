import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/background/background_job.dart';
import 'package:loopd/core/backup/backup_engine.dart';
import 'package:loopd/core/backup/weekly_backup_job.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/database/encrypted_executor.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/weekly_backup_setting.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/fake_backup_platform.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory work;
  late Directory data;
  late AppDatabase db;
  late FakeBackupPlatform platform;
  late WeeklyBackupSettingStore store;
  var now = DateTime(2026, 12, 6, 2);

  /// A new engine is a new process: nothing carries over but the database
  /// and the native record.
  BackupEngine engine() =>
      BackupEngine(db, platform, workDir: () async => work, dataDir: () async => data, clock: () => now);

  setUp(() async {
    work = await Directory.systemTemp.createTemp('loopd_weekly_work');
    data = await Directory.systemTemp.createTemp('loopd_weekly_data');
    db = AppDatabase(NativeDatabase.memory());
    platform = FakeBackupPlatform();
    store = WeeklyBackupSettingStore(db);
    now = DateTime(2026, 12, 6, 2);
    final ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', last4: '2210');
    // Set up, with a first good backup on Sunday 6 December.
    await engine().setUp(
      passphrase: 'a long made up phrase',
      folder: (uri: 'content://tree/loopd', name: 'Phone › Loopd'),
    );
    await engine().backUpNow();
    await engine().setWeekly(on: true);
    platform.calls.clear();
  });
  tearDown(() async {
    await db.close();
    await work.delete(recursive: true);
    await data.delete(recursive: true);
  });

  Matcher fails(BackupFailure failure) => throwsA(isA<BackupException>().having((e) => e.failure, 'failure', failure));
  Future<List<String>> verifiedIds() async => [
    for (final row
        in await db.customSelect("SELECT id FROM backup_runs WHERE status = 'verified' ORDER BY started_at").get())
      row.read<String>('id'),
  ];

  test('the switch schedules the daily check, and is off until turned on', () async {
    expect(platform.weeklyScheduled, isTrue);
    expect(await engine().watchWeekly().first, (on: true, failure: null));
    await engine().setWeekly(on: false);
    expect(platform.weeklyScheduled, isFalse);
    expect((await engine().watchWeekly().first).on, isFalse);
    // Opening Loopd schedules it again only if it is on.
    await engine().syncWeekly();
    expect(platform.weeklyScheduled, isFalse);
    await store.setOn(true);
    await engine().syncWeekly();
    expect(platform.weeklyScheduled, isTrue);
  });

  test('due a week after the newest good backup, by the calendar, so on the same weekday', () async {
    for (final day in [7, 12]) {
      now = DateTime(2026, 12, day, 23, 59);
      expect(await engine().backUpWeekly(), WeeklyOutcome.notDue, reason: '$day December');
    }
    expect(platform.calls, isEmpty);
    // Sunday 13 December, at 1 am: a week by the calendar, if not quite by the clock.
    now = DateTime(2026, 12, 13, 1);
    expect(await engine().backUpWeekly(), WeeklyOutcome.done);
    expect(platform.calls, ['startRun', 'part', 'part', 'part', 'finishRun', 'endRun', 'verify']);
    expect((await verifiedIds()).length, 2);
  });

  test('switched off, nothing runs', () async {
    await engine().setWeekly(on: false);
    now = DateTime(2026, 12, 20, 2);
    expect(await engine().backUpWeekly(), WeeklyOutcome.notDue);
    expect(platform.calls.where((c) => c == 'startRun'), isEmpty);
  });

  test('a run copies the database encrypted, hands its key over only at the end, and cleans up', () async {
    now = DateTime(2026, 12, 13, 2);
    expect(await engine().backUpWeekly(), WeeklyOutcome.done);

    final (bytes, key) = platform.lastCopy!;
    expect(key, platform.finishedKey);
    expect(bytes.take(16), isNot(equals('SQLite format 3\u0000'.codeUnits)), reason: 'encrypted');
    final check = File(p.join(work.path, 'check.db'))..writeAsBytesSync(bytes);
    final copy = sqlite3.open(check.path);
    try {
      applyEncryption(copy, key);
      expect(copy.select("SELECT name FROM accounts WHERE kind = 'bank'").single['name'], 'Primary');
    } finally {
      copy.close();
    }
    // The copy lived with the app's data, and is gone.
    expect(platform.runCopyPath, startsWith(p.join(data.path, BackupEngine.weeklyWorkFolder)));
    expect(File(platform.runCopyPath!).existsSync(), isFalse);
    expect(await store.run(), isNull);
    final status = await engine().watchStatus().first;
    expect(status.lastBackupAt, now);
  });

  test('stopped between parts, the next execution carries on from the same copy', () async {
    now = DateTime(2026, 12, 13, 2);
    var parts = 0;
    final outcome = await engine().backUpWeekly(stopRequested: () => parts++ >= 1);
    expect(outcome, WeeklyOutcome.stopped);
    expect(platform.calls, ['startRun', 'part']);
    final run = await store.run();
    expect(run, isNotNull);
    expect(File(run!.copyPath).existsSync(), isTrue);

    // Charging again an hour later, in a new process.
    now = DateTime(2026, 12, 13, 3);
    platform.calls.clear();
    expect(await engine().backUpWeekly(), WeeklyOutcome.done);
    // The two parts left, not the first again.
    expect(platform.calls, ['part', 'part', 'finishRun', 'endRun', 'verify']);
    expect(platform.runCopyPath, run.copyPath);
    expect((await verifiedIds()).last, run.id);
  });

  test('a run not finished within seven days is given up and its files removed', () async {
    now = DateTime(2026, 12, 13, 2);
    await engine().backUpWeekly(stopRequested: () => platform.calls.contains('part'));
    final first = (await store.run())!;

    now = DateTime(2026, 12, 20, 3);
    platform.calls.clear();
    expect(await engine().backUpWeekly(), WeeklyOutcome.done);
    expect(platform.abandoned, [first.id]);
    expect(platform.calls.first, 'abandonRun');
    expect(File(first.copyPath).existsSync(), isFalse);
    expect((await verifiedIds()).last, isNot(first.id));
  });

  test('Back up now made a newer backup: the weekly run is given up and not due', () async {
    now = DateTime(2026, 12, 13, 2);
    await engine().backUpWeekly(stopRequested: () => platform.calls.contains('part'));
    final first = (await store.run())!;
    now = DateTime(2026, 12, 13, 9);
    await engine().backUpNow();

    now = DateTime(2026, 12, 14, 2);
    expect(await engine().backUpWeekly(), WeeklyOutcome.notDue);
    expect(platform.abandoned, [first.id]);
    expect(await store.run(), isNull);
  });

  test('a run that cannot carry on starts again, once', () async {
    now = DateTime(2026, 12, 13, 2);
    await engine().backUpWeekly(stopRequested: () => platform.calls.contains('part'));
    final first = (await store.run())!;
    // The native record is lost (Loopd's data cleared, say).
    platform.runRecord = null;

    platform.calls.clear();
    expect(await engine().backUpWeekly(), WeeklyOutcome.done);
    expect(platform.calls.take(3), ['part', 'abandonRun', 'startRun']);
    expect((await verifiedIds()).last, isNot(first.id));
  });

  test('a failure ends the try, is shown, and the next try carries on', () async {
    now = DateTime(2026, 12, 13, 2);
    platform.failNextPart = BackupFailure.outOfSpace;
    await expectLater(engine().backUpWeekly(), fails(BackupFailure.outOfSpace));
    expect(await engine().watchWeekly().first, (on: true, failure: BackupFailure.outOfSpace));
    expect(await store.run(), isNotNull);

    now = DateTime(2026, 12, 14, 2);
    platform.calls.clear();
    expect(await engine().backUpWeekly(), WeeklyOutcome.done);
    expect(platform.calls.first, 'part');
    expect(await engine().watchWeekly().first, (on: true, failure: null));
  });

  test('a lost folder is said, and choosing a folder answers it', () async {
    now = DateTime(2026, 12, 13, 2);
    platform.writable = false;
    await expectLater(engine().backUpWeekly(), fails(BackupFailure.folderLost));
    expect((await engine().watchWeekly().first).failure, BackupFailure.folderLost);
    platform.writable = true;
    await engine().changeFolder((uri: 'content://tree/other', name: 'Drive › Loopd'));
    expect((await engine().watchWeekly().first).failure, isNull);
  });

  test('a run that does not read back is removed, and the next day starts a new one', () async {
    now = DateTime(2026, 12, 13, 2);
    platform.verifyFailures = 2;
    await expectLater(engine().backUpWeekly(), fails(BackupFailure.verifyFailed));
    expect(platform.deleted.last, contains(startsWith('loopd-')));
    expect(await store.run(), isNull);
    expect((await verifiedIds()).length, 1);

    now = DateTime(2026, 12, 14, 2);
    platform.calls.clear();
    expect(await engine().backUpWeekly(), WeeklyOutcome.done);
    expect(platform.calls.first, 'startRun');
  });

  test('stopped while reading back, the next execution only reads it back', () async {
    now = DateTime(2026, 12, 13, 2);
    await engine().backUpWeekly(stopRequested: () => platform.calls.contains('part'));
    // Then an execution wrote the rest and recorded its files, and was cut
    // off while reading them back.
    final run = (await store.run())!;
    while (await platform.writeNextPart(run.id) > 0) {}
    final written = await platform.finishRun(run.id, run.copyKey);
    await db.customStatement(
      "INSERT INTO backup_runs (id, folder_uri, started_at, status, files, total_bytes) VALUES (?, ?, ?, 'written', ?, ?)",
      [run.id, run.folderUri, run.startedAt, '["${written.files.join('","')}"]', written.totalBytes],
    );
    await store.saveRun(run.asChecking());

    platform.calls.clear();
    expect(await engine().backUpWeekly(), WeeklyOutcome.done);
    expect(platform.calls, ['endRun', 'verify']);
    expect((await verifiedIds()).last, run.id);
  });

  group('the background job', () {
    test('says done, stopped, or failed, and tries again when Back up now is running', () async {
      final job = WeeklyBackupJob(engine());
      expect(job.kind, 'backup.weekly');
      final notDue = await job.run(JobRun(runId: 'r1', attempt: 0));
      expect((notDue.outcome, notDue.detail), (JobOutcome.done, 'backup=not_due'));

      now = DateTime(2026, 12, 13, 2);
      final stopping = JobRun(runId: 'r2', attempt: 0)..requestStop();
      expect((await job.run(stopping)).outcome, JobOutcome.stopped);

      platform.failNextPart = BackupFailure.writeFailed;
      final failed = await job.run(JobRun(runId: 'r3', attempt: 0));
      expect((failed.outcome, failed.detail), (JobOutcome.failed, 'code=write_failed'));

      platform.holdWrite = Completer<void>();
      final manual = engine().backUpNow();
      await pumpEventQueue();
      expect((await job.run(JobRun(runId: 'r4', attempt: 0))).detail, 'backup=busy');
      platform.holdWrite!.complete();
      await manual;

      final done = await job.run(JobRun(runId: 'r5', attempt: 1));
      expect(done.outcome, JobOutcome.done);
    });
  });
}
