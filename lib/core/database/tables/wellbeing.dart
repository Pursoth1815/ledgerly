import 'package:drift/drift.dart';

// Screen time's daily summaries (proposal section 9), owned by
// `core/wellbeing` (Phase 9, part 2). Android keeps its usage events for a
// limited time, so each finished day is saved once, from the same figures
// Screen time shows, and never changed afterwards (ADR 0020).

/// One finished day of screen time, from local midnight.
@DataClassName('UsageDayRow')
class UsageDays extends Table {
  /// The day, yyyy-mm-dd.
  TextColumn get day => text()();

  /// Milliseconds on screen in each of the 24 hours, comma-separated.
  TextColumn get hours => text()();

  /// How many times the phone was unlocked.
  IntColumn get unlocks => integer()();

  /// UTC milliseconds.
  IntColumn get savedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {day};

  @override
  bool get isStrict => true;
}

/// One app's use on a saved day: apps in the app drawer only (ADR 0020).
@DataClassName('UsageAppDayRow')
class UsageAppDays extends Table {
  TextColumn get day => text().references(UsageDays, #day, onDelete: KeyAction.cascade)();

  /// The app's package name, such as `com.example.app`.
  TextColumn get packageName => text()();

  /// Milliseconds on screen.
  IntColumn get millis => integer()();

  /// How many times it came to the front.
  IntColumn get opens => integer()();

  @override
  Set<Column<Object>> get primaryKey => {day, packageName};

  @override
  bool get isStrict => true;
}
