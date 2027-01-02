import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/planner.dart';

part 'planner_dao.g.dart';

/// Reads and writes the notes, their checklist rows and the tasks. Used
/// only inside `core/planner`.
@DriftAccessor(tables: [Notes, NoteItems, Tasks, PaymentRefusals, BankDebits, RepeatAnswers])
class PlannerDao extends DatabaseAccessor<AppDatabase> with _$PlannerDaoMixin {
  PlannerDao(super.attachedDatabase);

  /// Emits once now and again after every change to a note or its rows.
  Stream<void> watchChanges() => customSelect("SELECT 'notes'", readsFrom: {notes, noteItems}).watch().map((_) {});

  Future<List<NoteRow>> allNotes() => select(notes).get();

  Future<NoteRow?> noteById(String id) => (select(notes)..where((note) => note.id.equals(id))).getSingleOrNull();

  /// Every checklist row, in order within each note.
  Future<List<NoteItemRow>> allItems() =>
      (select(noteItems)..orderBy([(item) => OrderingTerm.asc(item.position)])).get();

  Future<List<NoteItemRow>> itemsOf(String id) =>
      (select(noteItems)
            ..where((item) => item.noteId.equals(id))
            ..orderBy([(item) => OrderingTerm.asc(item.position)]))
          .get();

  /// Writes [row] and puts [items] in place of the note's rows, in one go.
  Future<void> put(NotesCompanion row, List<NoteItemsCompanion> items, {required bool isNew}) => transaction(() async {
    final id = row.id.value;
    if (isNew) {
      await into(notes).insert(row);
    } else {
      await (update(notes)..where((note) => note.id.equals(id))).write(row);
    }
    await (delete(noteItems)..where((item) => item.noteId.equals(id))).go();
    for (final item in items) {
      await into(noteItems).insert(item);
    }
  });

  Future<int> setPinned(String id, {required bool pinned}) =>
      (update(notes)..where((note) => note.id.equals(id))).write(NotesCompanion(pinned: Value(pinned)));

  /// Deletes the note; its rows go with it.
  Future<int> remove(String id) => (delete(notes)..where((note) => note.id.equals(id))).go();

  /// Emits once now and again after every change to a task, or to what the
  /// bank said about one.
  Stream<void> watchTaskChanges() => customSelect("SELECT 'tasks'", readsFrom: {tasks, bankDebits}).watch().map((_) {});

  Future<List<TaskRow>> allTasks() => select(tasks).get();

  Future<TaskRow?> taskById(String id) => (select(tasks)..where((task) => task.id.equals(id))).getSingleOrNull();

  Future<void> insertTask(TasksCompanion row) => into(tasks).insert(row);

  Future<int> changeTask(String id, TasksCompanion row) =>
      (update(tasks)..where((task) => task.id.equals(id))).write(row);

  Future<int> removeTask(String id) => (delete(tasks)..where((task) => task.id.equals(id))).go();

  /// Emits once now and again after every change that can match a payment
  /// with an expense, or answer the question about one.
  Stream<void> watchMatchChanges() => customSelect(
    "SELECT 'payment_matches'",
    readsFrom: {
      tasks,
      paymentRefusals,
      bankDebits,
      repeatAnswers,
      attachedDatabase.ledgerTransactions,
      attachedDatabase.postings,
      // A card renamed, or saved after the bank named it.
      attachedDatabase.accounts,
    },
  ).watch().map((_) {});

  Future<Set<String>> refusals() async => {for (final row in await select(paymentRefusals).get()) row.expenseId};

  Future<void> addRefusal(String expenseId, int now) => into(paymentRefusals).insert(
    PaymentRefusalsCompanion.insert(expenseId: expenseId, createdAt: now),
    mode: InsertMode.insertOrIgnore,
  );

  Future<void> removeRefusal(String expenseId) =>
      (delete(paymentRefusals)..where((row) => row.expenseId.equals(expenseId))).go();

  Future<List<BankDebitRow>> allBankDebits() => select(bankDebits).get();

  Future<void> insertBankDebit(BankDebitsCompanion row) => into(bankDebits).insert(row);

  Future<int> changeBankDebit(String id, BankDebitsCompanion row) =>
      (update(bankDebits)..where((debit) => debit.id.equals(id))).write(row);

  /// Forgets those due before [day], yyyy-mm-dd.
  Future<int> removeBankDebitsBefore(String day) =>
      (delete(bankDebits)..where((debit) => debit.dueDate.isSmallerThanValue(day))).go();

  Future<List<RepeatAnswerRow>> allRepeatAnswers() => select(repeatAnswers).get();

  Future<void> putRepeatAnswer(RepeatAnswersCompanion row) => into(repeatAnswers).insertOnConflictUpdate(row);

  Future<int> removeRepeatAnswer(String shopKey) =>
      (delete(repeatAnswers)..where((answer) => answer.shopKey.equals(shopKey))).go();

  /// Runs [action] as one write.
  Future<T> inTransaction<T>(Future<T> Function() action) => transaction(action);
}
