import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../platform/usage_platform.dart';
import 'screen_time.dart';
import 'usage_days_dao.dart';

part 'wellbeing_engine.g.dart';

final _log = Logger('core.wellbeing');

/// Screen time's figures (proposal section 9, ADR 0020): read from Android
/// when asked, with each finished day saved once, so the figures last longer
/// than Android keeps its usage events (Phase 9, part 2). Today is never
/// saved, and a saved day is never changed.
class WellbeingEngine {
  WellbeingEngine(AppDatabase database, this._platform) : _dao = UsageDaysDao(database);

  final UsageDaysDao _dao;
  final UsagePlatform _platform;

  /// The most days Android is asked for at once (`UsageApiImpl` allows 31).
  static const mostDays = 31;

  /// The day [catchUp] last had nothing left to save.
  DateTime? _caughtUpOn;

  /// The last 14 days at [now], each finished day saved first; null while
  /// usage access is off, and on iOS.
  Future<ScreenTime?> read(DateTime now) async {
    if (!await _platform.hasAccess()) return null;
    final report = await _platform.read(ScreenTime.comparisonDays);
    final days = usageDaysOf(report);
    await _save(days, now);
    return ScreenTime.fromReport(report, now, saved: await _savedFrom(days.first.day));
  }

  /// Saves the finished days not saved yet, reading from Android only the
  /// days since the newest saved one: all it keeps (up to 31) the first
  /// time. Run when Loopd opens and by the daily job. Returns how many days
  /// were saved; null while usage access is off.
  Future<int?> catchUp(DateTime now) async {
    if (!await _platform.hasAccess()) return null;
    final today = _midnight(now);
    if (_caughtUpOn == today) return 0;
    final newest = await _dao.newestDay();
    final yesterday = _midnight(today.subtract(const Duration(hours: 12)));
    var saved = 0;
    if (newest == null || dayKey(yesterday).compareTo(newest) > 0) {
      final days = newest == null ? mostDays : _daysBetween(_parse(newest), today).clamp(2, mostDays);
      saved = await _save(usageDaysOf(await _platform.read(days)), now);
    }
    _caughtUpOn = today;
    return saved;
  }

  /// Saves the finished days among [days] that have figures and are not
  /// saved yet.
  Future<int> _save(List<UsageDay> days, DateTime now) async {
    final today = _midnight(now);
    final finished = {
      for (final d in days)
        if (d.known && d.day.isBefore(today)) dayKey(d.day): d,
    };
    if (finished.isEmpty) return 0;
    final saved = await _dao.savedAmong(finished.keys.toList());
    final fresh = {
      for (final e in finished.entries)
        if (!saved.contains(e.key)) e.key: e.value,
    };
    if (fresh.isEmpty) return 0;
    final at = now.toUtc().millisecondsSinceEpoch;
    await _dao.insertDays(
      [
        for (final e in fresh.entries)
          UsageDaysCompanion.insert(
            day: e.key,
            hours: e.value.hours.map((h) => h.inMilliseconds).join(','),
            unlocks: e.value.unlocks,
            savedAt: at,
          ),
      ],
      [
        for (final e in fresh.entries)
          for (final a in e.value.apps)
            UsageAppDaysCompanion.insert(
              day: e.key,
              packageName: a.packageName,
              millis: a.time.inMilliseconds,
              opens: a.opens,
            ),
      ],
    );
    _log.info('days_saved count=${fresh.length}');
    return fresh.length;
  }

  Future<List<UsageDay>> _savedFrom(DateTime from) async {
    final key = dayKey(from);
    final apps = <String, List<AppUse>>{};
    for (final a in await _dao.appsFrom(key)) {
      (apps[a.day] ??= []).add(
        AppUse(
          packageName: a.packageName,
          time: Duration(milliseconds: a.millis),
          opens: a.opens,
        ),
      );
    }
    return [
      for (final d in await _dao.daysFrom(key))
        UsageDay(day: _parse(d.day), hours: _hours(d.hours), unlocks: d.unlocks, apps: apps[d.day] ?? const []),
    ];
  }

  /// The 24 hours saved as "ms,ms,…".
  static List<Duration> _hours(String saved) {
    final parts = saved.split(',');
    return [for (var h = 0; h < 24; h++) Duration(milliseconds: h < parts.length ? int.tryParse(parts[h]) ?? 0 : 0)];
  }

  static DateTime _midnight(DateTime t) => DateTime(t.year, t.month, t.day);

  static DateTime _parse(String key) => DateTime.parse(key);

  /// Whole days from [from] to [to], both local midnights.
  static int _daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}

/// A saved day's key: yyyy-mm-dd.
String dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

@Riverpod(keepAlive: true)
WellbeingEngine wellbeingEngine(Ref ref) =>
    WellbeingEngine(ref.watch(appDatabaseProvider), ref.watch(usagePlatformProvider));
