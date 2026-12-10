// Drift's column CHECK constraints name the column inside its own getter,
// which this lint misreads as recursion.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// Planner (proposal section 8), owned by `core/planner`. Notes first (Phase
// 7, part 1); tasks join in part 2.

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
