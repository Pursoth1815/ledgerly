import '../background/background_job.dart';
import '../database/app_database.dart';
import '../platform/platform_api.g.dart';
import '../platform/usage_platform.dart';
import 'wellbeing_engine.dart';

/// Saves Screen time's finished days about once a day, even when Loopd is
/// not opened (Phase 9, part 2, ADR 0013 and 0020). Loopd also does this
/// each time it opens, so a day the job misses is saved then, as long as
/// Android still keeps it.
class WellbeingDailyJob implements BackgroundJob {
  WellbeingDailyJob(this._engine, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// The kind Kotlin schedules (`UsageApiImpl.DAILY_KIND`).
  static const jobKind = 'wellbeing.daily';

  final WellbeingEngine _engine;
  final DateTime Function() _clock;

  @override
  String get kind => jobKind;

  @override
  Future<JobResult> run(JobRun run) async {
    final saved = await _engine.catchUp(_clock());
    return JobResult(outcome: JobOutcome.done, detail: saved == null ? 'access=off' : 'saved=$saved');
  }
}

/// The job, over the database of the engine it runs in.
WellbeingDailyJob wellbeingDailyJobFor(AppDatabase database) =>
    WellbeingDailyJob(WellbeingEngine(database, UsagePlatform()));
