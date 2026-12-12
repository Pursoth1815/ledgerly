import '../background/background_job.dart';
import '../database/app_database.dart';
import '../errors/app_exception.dart';
import '../platform/platform_api.g.dart';
import 'backup_engine.dart';
import 'backup_platform.dart';

/// The weekly automatic backup's background job (ADR 0011, 0013). Android
/// starts it about once a day, only while the phone is charging; it backs up
/// once the newest good backup is a week old.
///
/// Stopped between parts (Android's limits, the charger unplugged, or Loopd
/// opening), it is retried and carries on. A failure ends today's try; the
/// next day's carries on from the last part, and the Backup page says why.
class WeeklyBackupJob implements BackgroundJob {
  WeeklyBackupJob(this._engine);

  /// The kind Kotlin schedules (`BackupApiImpl.WEEKLY_KIND`).
  static const jobKind = 'backup.weekly';

  final BackupEngine _engine;

  @override
  String get kind => jobKind;

  @override
  Future<JobResult> run(JobRun run) async {
    try {
      final outcome = await _engine.backUpWeekly(stopRequested: () => run.stopRequested);
      return switch (outcome) {
        WeeklyOutcome.stopped => JobResult(outcome: JobOutcome.stopped, detail: 'backup=stopped'),
        WeeklyOutcome.done => JobResult(outcome: JobOutcome.done, detail: 'backup=done'),
        WeeklyOutcome.notDue => JobResult(outcome: JobOutcome.done, detail: 'backup=not_due'),
      };
    } on BackupException catch (e) {
      // Back up now is running: try again shortly.
      if (e.failure == BackupFailure.busy) return JobResult(outcome: JobOutcome.stopped, detail: 'backup=busy');
      return JobResult(outcome: JobOutcome.failed, detail: 'code=${e.failure.code}');
    }
  }
}

/// The job, over the database of the engine it runs in.
WeeklyBackupJob weeklyBackupJobFor(AppDatabase database) =>
    WeeklyBackupJob(BackupEngine(database, PigeonBackupPlatform()));
