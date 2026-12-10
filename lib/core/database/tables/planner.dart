// Drift's column CHECK constraints name the column inside its own getter,
// which this lint misreads as recursion.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// Planner (proposal section 8), owned by `core/planner`: notes (Phase 7,
// part 1) and tasks (part 2).

/// One note: plain text or a checklist, with one of six colours, pinned or
/// not. Notes have no folders (owner, 15 Nov 2026).
@DataClassName('NoteRow')
class Notes extends Table {
  TextColumn get id => text()();

  /// Empty when none was given.
  TextColumn get title => text()();

  /// text or checklist (mockup 8b's switch).
  TextColumn get kind => text().check(kind.isIn(const ['text', 'checklist']))();

  /// A text note's words; empty for a checklist, whose rows are note items.
  TextColumn get body => text()();

  /// sand, mint, sky, rose, lilac or lemon.
  TextColumn get colour => text().check(colour.isIn(const ['sand', 'mint', 'sky', 'rose', 'lilac', 'lemon']))();

  BoolColumn get pinned => boolean()();

  /// UTC milliseconds. Pinning a note does not change [updatedAt]: notes are
  /// listed by when they were last edited.
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// One row of a checklist note, in [position] order.
@DataClassName('NoteItemRow')
class NoteItems extends Table {
  TextColumn get noteId => text().references(Notes, #id, onDelete: KeyAction.cascade)();

  /// 0 for the first row.
  IntColumn get position => integer().check(position.isBiggerOrEqualValue(0))();
  TextColumn get itemText => text()();
  BoolColumn get done => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {noteId, position};

  @override
  bool get isStrict => true;
}

/// One task (Phase 7, part 2; mockups 9, 9b and 9c). A repeating task is one
/// row that moves to its next date when ticked; each time it is ticked, a
/// done copy is kept for Completed, pointing back with [repeatOf].
@DataClassName('TaskRow')
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();

  /// Empty when none were given.
  TextColumn get details => text()();

  /// The day it is due, yyyy-mm-dd.
  TextColumn get dueDate => text()();

  /// The time, in minutes after midnight; null for any time that day.
  IntColumn get dueMinute => integer().nullable().check(dueMinute.isBetweenValues(0, 1439))();

  /// at_time, 10_min or 1_hour before the time; null for no reminder. Only
  /// a task with a time has one.
  TextColumn get remind => text().nullable().check(remind.isIn(const ['at_time', '10_min', '1_hour']))();

  /// none, daily, weekly or monthly.
  TextColumn get repeat => text().check(repeat.isIn(const ['none', 'daily', 'weekly', 'monthly']))();

  /// A monthly task's own day of the month, so the 31st comes back after a
  /// shorter month; null otherwise.
  IntColumn get repeatDay => integer().nullable().check(repeatDay.isBetweenValues(1, 31))();

  /// When it was ticked, UTC milliseconds; null while it is open.
  IntColumn get doneAt => integer().nullable()();

  /// For a done copy of a repeating task, the task it came from. Not a
  /// foreign key: the copy stays in Completed if that task is deleted.
  TextColumn get repeatOf => text().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
