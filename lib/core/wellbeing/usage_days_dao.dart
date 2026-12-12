import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/wellbeing.dart';

part 'usage_days_dao.g.dart';

/// Reads and writes Screen time's saved days. Used only inside
/// `core/wellbeing`.
@DriftAccessor(tables: [UsageDays, UsageAppDays])
class UsageDaysDao extends DatabaseAccessor<AppDatabase> with _$UsageDaysDaoMixin {
  UsageDaysDao(super.attachedDatabase);

  /// The newest saved day, yyyy-mm-dd; null when none is saved.
  Future<String?> newestDay() async {
    final newest = usageDays.day.max();
    final query = selectOnly(usageDays)..addColumns([newest]);
    return (await query.getSingle()).read(newest);
  }

  /// Which of [days] are saved already.
  Future<Set<String>> savedAmong(List<String> days) async {
    final query = selectOnly(usageDays)
      ..addColumns([usageDays.day])
      ..where(usageDays.day.isIn(days));
    return {for (final row in await query.get()) row.read(usageDays.day)!};
  }

  /// The saved days from [day] on, oldest first.
  Future<List<UsageDayRow>> daysFrom(String day) =>
      (select(usageDays)
            ..where((d) => d.day.isBiggerOrEqualValue(day))
            ..orderBy([(d) => OrderingTerm.asc(d.day)]))
          .get();

  /// The apps of the saved days from [day] on.
  Future<List<UsageAppDayRow>> appsFrom(String day) =>
      (select(usageAppDays)..where((a) => a.day.isBiggerOrEqualValue(day))).get();

  /// Saves [days] with their [apps], leaving any day already saved as it is.
  Future<void> insertDays(List<UsageDaysCompanion> days, List<UsageAppDaysCompanion> apps) => transaction(() async {
    await batch((b) {
      b.insertAll(usageDays, days, mode: InsertMode.insertOrIgnore);
      b.insertAll(usageAppDays, apps, mode: InsertMode.insertOrIgnore);
    });
  });
}
