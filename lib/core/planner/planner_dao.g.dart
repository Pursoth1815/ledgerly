// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planner_dao.dart';

// ignore_for_file: type=lint
mixin _$PlannerDaoMixin on DatabaseAccessor<AppDatabase> {
  $NotesTable get notes => attachedDatabase.notes;
  $NoteItemsTable get noteItems => attachedDatabase.noteItems;
  $TasksTable get tasks => attachedDatabase.tasks;
  $PaymentRefusalsTable get paymentRefusals => attachedDatabase.paymentRefusals;
  $BankDebitsTable get bankDebits => attachedDatabase.bankDebits;
  $RepeatAnswersTable get repeatAnswers => attachedDatabase.repeatAnswers;
  PlannerDaoManager get managers => PlannerDaoManager(this);
}

class PlannerDaoManager {
  final _$PlannerDaoMixin _db;
  PlannerDaoManager(this._db);
  $$NotesTableTableManager get notes => $$NotesTableTableManager(_db.attachedDatabase, _db.notes);
  $$NoteItemsTableTableManager get noteItems => $$NoteItemsTableTableManager(_db.attachedDatabase, _db.noteItems);
  $$TasksTableTableManager get tasks => $$TasksTableTableManager(_db.attachedDatabase, _db.tasks);
  $$PaymentRefusalsTableTableManager get paymentRefusals =>
      $$PaymentRefusalsTableTableManager(_db.attachedDatabase, _db.paymentRefusals);
  $$BankDebitsTableTableManager get bankDebits => $$BankDebitsTableTableManager(_db.attachedDatabase, _db.bankDebits);
  $$RepeatAnswersTableTableManager get repeatAnswers =>
      $$RepeatAnswersTableTableManager(_db.attachedDatabase, _db.repeatAnswers);
}
