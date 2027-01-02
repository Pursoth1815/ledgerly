// Drift's column CHECK constraints name the column inside its own getter,
// which this lint misreads as recursion.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// Planner (proposal section 8), owned by `core/planner`: notes (Phase 7,
// part 1) and tasks (part 2).

/// One note: plain text or a checklist, with a colour, pinned or not. Notes have no folders (owner, 15 Nov 2026).
@DataClassName('NoteRow')
class Notes extends Table {
  TextColumn get id => text()();

  /// Empty when none was given.
  TextColumn get title => text()();

  /// text or checklist (mockup 8b's switch).
  TextColumn get kind => text().check(kind.isIn(const ['text', 'checklist']))();

  /// A text note's words; empty for a checklist, whose rows are note items.
  TextColumn get body => text()();

  /// One of the planner's six note colours, or any other as "#22D3EE".
  TextColumn get colour => text().check(
    colour.isIn(const ['sand', 'mint', 'sky', 'rose', 'lilac', 'lemon']) |
        const CustomExpression<bool>("colour GLOB '#[0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F]'"),
  )();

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

/// One task (Phase 7, part 2; mockups 9, 9b and 9c), or with an
/// [amountPaise] a payment (Phase 12, part 1). A repeating task is one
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

  /// none, daily, weekly, monthly, yearly, or every so many days or months.
  TextColumn get repeat =>
      text().check(repeat.isIn(const ['none', 'daily', 'weekly', 'monthly', 'yearly', 'days', 'months']))();

  /// How many days or months; null for the other repeats.
  IntColumn get repeatEvery => integer().nullable().check(repeatEvery.isBiggerThanValue(0))();

  /// The day of the month a monthly or yearly task keeps, so the 31st comes
  /// back after a shorter month; null otherwise.
  IntColumn get repeatDay => integer().nullable().check(repeatDay.isBetweenValues(1, 31))();

  /// When it was ticked, UTC milliseconds; null while it is open.
  IntColumn get doneAt => integer().nullable()();

  /// What a payment is expected to cost, in paise; null for a task.
  IntColumn get amountPaise => integer().nullable().check(amountPaise.isBiggerThanValue(0))();

  /// The expense category a payment was last saved with. Not a foreign key:
  /// a category removed since shows the plain ₹ icon.
  TextColumn get categoryId => text().nullable()();

  /// The expense that closed a payment; on an open one, the expense that
  /// closes it once saved. Not a foreign key: it is noted before the expense
  /// is saved.
  TextColumn get expenseId => text().nullable()();

  /// The shop a payment is paid to, learnt when the owner said "Yes": its
  /// Paid to name, capitals and spaces ignored (Phase 12, part 1, PR B).
  TextColumn get shopKey => text().nullable()();

  /// The owner said a payment of another amount was this one: its amount
  /// changes, so the next one at its shop is not asked about.
  BoolColumn get amountVaries => boolean().withDefault(const Constant(false))();

  /// For a closed payment: what was paid, when that is not [amountPaise].
  IntColumn get paidPaise => integer().nullable().check(paidPaise.isBiggerThanValue(0))();

  /// What was paid before a payment was added from "Repeat?", oldest first,
  /// in paise with commas between (Phase 12, part 1, PR C). With what is paid
  /// after, it gives the usual amount of one whose amount changes.
  TextColumn get earlierPaise => text().nullable()();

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

/// Expenses the owner said are not an Agenda payment ("No" or "Neither"), so
/// they are never asked about again (Phase 12, part 1, PR B).
@DataClassName('PaymentRefusal')
class PaymentRefusals extends Table {
  /// Not a foreign key: `core/planner` owns this table, the ledger its own.
  TextColumn get expenseId => text()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {expenseId};

  @override
  bool get isStrict => true;
}

/// Debits the bank said are still to come (Phase 12, part 1, PR C). They are
/// information, never money: the Agenda shows them until they are paid.
@DataClassName('BankDebitRow')
class BankDebits extends Table {
  TextColumn get id => text()();

  /// The shop as the bank writes it, and with capitals and spaces ignored.
  TextColumn get name => text()();
  TextColumn get shopKey => text()();
  IntColumn get amountPaise => integer().check(amountPaise.isBiggerThanValue(0))();

  /// The day it is due by, yyyy-mm-dd.
  TextColumn get dueDate => text()();

  /// The credit card it will be taken from: its bank's SMS code, and its
  /// last four digits, null for one told before they were kept.
  TextColumn get cardCode => text().nullable()();
  TextColumn get cardLast4 => text().nullable()();

  /// The bank's reference for the standing instruction, the same each time.
  TextColumn get reference => text().nullable()();

  /// The payment the owner saved it as. Not a foreign key: if that is
  /// deleted, the bank's row shows again.
  TextColumn get taskId => text().nullable()();

  /// When the bank first told of it, UTC milliseconds.
  IntColumn get toldAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// What the owner answered to "Repeat?" for a shop, and the shops never to
/// ask about (Phase 12, part 1, PR C).
@DataClassName('RepeatAnswerRow')
class RepeatAnswers extends Table {
  TextColumn get shopKey => text()();

  /// When "Yes" or "No" was tapped, UTC milliseconds, for the three a day;
  /// null for a payment stopped or deleted without being asked.
  IntColumn get answeredAt => integer().nullable()();

  /// "No", or its payment was stopped or deleted.
  BoolColumn get never => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {shopKey};

  @override
  bool get isStrict => true;
}
