import 'dart:math';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';
import 'planner_dao.dart';
import 'planner_types.dart';

part 'tasks_engine.g.dart';

/// Saves, changes, ticks and lists tasks (proposal section 8, mockups 9,
/// 9b and 9c). The only writer of the tasks table.
///
/// Ticking a repeating task keeps a done copy of that time for Completed
/// and moves the task to its next date ([nextTaskDate]; owner, 10 Dec
/// 2026). Unticking the copy makes the task due on that date again.
class TasksEngine {
  TasksEngine(AppDatabase db, {DateTime Function()? clock, Random? random})
    : _dao = PlannerDao(db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final PlannerDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Every task, open and done, as they change.
  Stream<List<Task>> watchTasks() => _dao.watchTaskChanges().asyncMap((_) => tasks());

  /// Every task, open and done.
  Future<List<Task>> tasks() async => [for (final row in await _dao.allTasks()) _task(row)];

  Future<Task?> task(String id) async {
    final row = await _dao.taskById(id);
    return row == null ? null : _task(row);
  }

  /// Saves a new task and returns its id.
  Future<String> add(TaskInput input) async {
    final id = _newId();
    final now = _now;
    await _dao.insertTask(_row(_checked(input), id: id, createdAt: now, updatedAt: now));
    return id;
  }

  /// Changes task [id]. A monthly task takes its new date's day as its own.
  Future<void> edit(String id, TaskInput input) async {
    final checked = _checked(input);
    final existing = await _dao.taskById(id);
    if (existing == null) throw const PlannerException(PlannerFailure.notFound);
    await _dao.changeTask(
      id,
      _row(
        checked,
        id: id,
        createdAt: existing.createdAt,
        updatedAt: _now,
      ).copyWith(doneAt: Value(existing.doneAt), repeatOf: Value(existing.repeatOf)),
    );
  }

  /// Deletes task [id] and returns it, so Undo can put it back.
  Future<Task> delete(String id) async {
    final existing = await task(id);
    if (existing == null) throw const PlannerException(PlannerFailure.notFound);
    await _dao.removeTask(id);
    return existing;
  }

  /// Puts back a task that [delete] removed.
  Future<void> restore(Task task) async {
    if (await _dao.taskById(task.id) != null) return;
    await _dao.insertTask(
      _row(task.input, id: task.id, createdAt: task.createdAt.toUtc().millisecondsSinceEpoch, updatedAt: _now).copyWith(
        repeatDay: Value(task.monthDay),
        doneAt: Value(task.doneAt?.toUtc().millisecondsSinceEpoch),
        repeatOf: Value(task.repeatOf),
      ),
    );
  }

  /// Ticks task [id]. A task that repeats moves to its next date, and a
  /// done copy of this time goes to Completed.
  Future<TaskTick> tick(String id) => _dao.inTransaction(() async {
    final row = await _dao.taskById(id);
    if (row == null) throw const PlannerException(PlannerFailure.notFound);
    final task = _task(row);
    final now = _now;
    if (task.isDone) return TaskTick(taskId: id);
    if (task.repeat == TaskRepeat.none) {
      await _dao.changeTask(id, TasksCompanion(doneAt: Value(now), updatedAt: Value(now)));
      return TaskTick(taskId: id);
    }
    final next = nextTaskDate(task.repeat, task.due, _clock(), monthDay: task.monthDay);
    final copyId = _newId();
    await _dao.insertTask(
      _row(
        TaskInput(title: task.title, details: task.details, due: task.due, minute: task.minute),
        id: copyId,
        createdAt: now,
        updatedAt: now,
      ).copyWith(doneAt: Value(now), repeatOf: Value(id)),
    );
    await _dao.changeTask(id, TasksCompanion(dueDate: Value(_date(next)), updatedAt: Value(now)));
    return TaskTick(taskId: id, copyId: copyId, previousDue: task.due, next: next);
  });

  /// Takes back what [tick] did.
  Future<void> undoTick(TaskTick tick) => _dao.inTransaction(() async {
    final copyId = tick.copyId;
    if (copyId == null) {
      await _dao.changeTask(tick.taskId, TasksCompanion(doneAt: const Value(null), updatedAt: Value(_now)));
      return;
    }
    await _dao.removeTask(copyId);
    await _dao.changeTask(
      tick.taskId,
      TasksCompanion(dueDate: Value(_date(tick.previousDue!)), updatedAt: Value(_now)),
    );
  });

  /// Unticks done task [id]. The done copy of a repeating task goes, and
  /// the task is due on that date again if it had moved past it; with the
  /// task deleted, the copy becomes an open task of its own.
  Future<void> untick(String id) => _dao.inTransaction(() async {
    final row = await _dao.taskById(id);
    if (row == null) throw const PlannerException(PlannerFailure.notFound);
    final now = _now;
    final seriesId = row.repeatOf;
    final series = seriesId == null ? null : await _dao.taskById(seriesId);
    if (series == null) {
      await _dao.changeTask(
        id,
        TasksCompanion(doneAt: const Value(null), repeatOf: const Value(null), updatedAt: Value(now)),
      );
      return;
    }
    await _dao.removeTask(id);
    if (row.dueDate.compareTo(series.dueDate) < 0) {
      await _dao.changeTask(series.id, TasksCompanion(dueDate: Value(row.dueDate), updatedAt: Value(now)));
    }
  });

  /// Tidies [input] and refuses a task with no words. A reminder needs a
  /// time.
  static TaskInput _checked(TaskInput input) {
    final title = input.title.trim();
    if (title.isEmpty) throw const PlannerException(PlannerFailure.emptyTask);
    return TaskInput(
      title: title,
      details: input.details.trim(),
      due: taskDay(input.due),
      minute: input.minute,
      remind: input.minute == null ? null : input.remind,
      repeat: input.repeat,
    );
  }

  static TasksCompanion _row(TaskInput input, {required String id, required int createdAt, required int updatedAt}) =>
      TasksCompanion(
        id: Value(id),
        title: Value(input.title),
        details: Value(input.details),
        dueDate: Value(_date(input.due)),
        dueMinute: Value(input.minute),
        remind: Value(input.remind?.db),
        repeat: Value(input.repeat.db),
        repeatDay: Value(input.repeat == TaskRepeat.monthly ? input.due.day : null),
        doneAt: const Value(null),
        repeatOf: const Value(null),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
      );

  static String _date(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  static DateTime _parse(String date) {
    final [year, month, day] = [for (final part in date.split('-')) int.parse(part)];
    return DateTime(year, month, day);
  }

  static Task _task(TaskRow row) => Task(
    id: row.id,
    title: row.title,
    details: row.details,
    due: _parse(row.dueDate),
    minute: row.dueMinute,
    remind: TaskRemind.fromDb(row.remind),
    repeat: TaskRepeat.fromDb(row.repeat),
    monthDay: row.repeatDay,
    doneAt: row.doneAt == null ? null : DateTime.fromMillisecondsSinceEpoch(row.doneAt!, isUtc: true).toLocal(),
    repeatOf: row.repeatOf,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true).toLocal(),
  );
}

@Riverpod(keepAlive: true)
TasksEngine tasksEngine(Ref ref) => TasksEngine(ref.watch(appDatabaseProvider));
