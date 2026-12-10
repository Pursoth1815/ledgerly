import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';

/// Tasks (proposal section 8; repeats agreed with the owner on 10 Dec
/// 2026). Every title is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TasksEngine tasks;
  late DateTime now;

  Matcher fails(PlannerFailure failure) =>
      throwsA(isA<PlannerException>().having((e) => e.failure, 'failure', failure));

  setUp(() {
    now = DateTime(2026, 12, 15, 9);
    db = AppDatabase(NativeDatabase.memory());
    tasks = TasksEngine(db, clock: () => now);
  });
  tearDown(() => db.close());

  group('nextTaskDate', () {
    final today = DateTime(2026, 12, 15);

    test('daily, weekly and monthly from a task due today', () {
      expect(nextTaskDate(TaskRepeat.daily, today, today), DateTime(2026, 12, 16));
      expect(nextTaskDate(TaskRepeat.weekly, today, today), DateTime(2026, 12, 22));
      expect(nextTaskDate(TaskRepeat.monthly, today, today), DateTime(2027, 1, 15));
    });

    test('missed days do not pile up: the next date is after today', () {
      expect(nextTaskDate(TaskRepeat.daily, DateTime(2026, 12, 12), today), DateTime(2026, 12, 16));
      expect(nextTaskDate(TaskRepeat.weekly, DateTime(2026, 12, 1), today), DateTime(2026, 12, 22));
      expect(nextTaskDate(TaskRepeat.monthly, DateTime(2026, 12, 1), today), DateTime(2027, 1, 1));
    });

    test('ticked early, it moves on from its own date', () {
      expect(nextTaskDate(TaskRepeat.monthly, DateTime(2027, 1, 1), DateTime(2026, 12, 28)), DateTime(2027, 2, 1));
      expect(nextTaskDate(TaskRepeat.daily, DateTime(2026, 12, 16), today), DateTime(2026, 12, 17));
    });

    test('the 31st falls on a shorter month\'s last day, then comes back', () {
      final jan31 = DateTime(2027, 1, 31);
      final feb = nextTaskDate(TaskRepeat.monthly, jan31, jan31, monthDay: 31);
      expect(feb, DateTime(2027, 2, 28));
      expect(nextTaskDate(TaskRepeat.monthly, feb, feb, monthDay: 31), DateTime(2027, 3, 31));
      expect(nextTaskDate(TaskRepeat.monthly, DateTime(2027, 12, 31), DateTime(2027, 12, 31)), DateTime(2028, 1, 31));
    });
  });

  test('saves a task, trimmed; a reminder needs a time', () async {
    final id = await tasks.add(
      TaskInput(
        title: '  Call electrician ',
        details: ' Fan ',
        due: DateTime(2026, 12, 15, 13),
        minute: 18 * 60,
        remind: TaskRemind.tenMinutes,
      ),
    );
    final task = (await tasks.task(id))!;
    expect(task.title, 'Call electrician');
    expect(task.details, 'Fan');
    expect(task.due, DateTime(2026, 12, 15));
    expect(task.minute, 18 * 60);
    expect(task.remind, TaskRemind.tenMinutes);
    expect(task.isDone, isFalse);

    final noTime = await tasks.add(TaskInput(title: 'Any time', due: now, remind: TaskRemind.atTime));
    expect((await tasks.task(noTime))!.remind, isNull);
  });

  test('a task with no words is refused', () async {
    await expectLater(tasks.add(TaskInput(title: '  ', due: now)), fails(PlannerFailure.emptyTask));
  });

  test('a one-off task is ticked, and unticked', () async {
    final id = await tasks.add(TaskInput(title: 'Renew insurance', due: now));
    final tick = await tasks.tick(id);
    expect(tick.copyId, isNull);
    expect((await tasks.task(id))!.doneAt, now);
    await tasks.untick(id);
    expect((await tasks.task(id))!.isDone, isFalse);
    await tasks.tick(id);
    await tasks.undoTick(tick);
    expect((await tasks.task(id))!.isDone, isFalse);
  });

  test('a repeating task moves to its next date and leaves a done copy', () async {
    final id = await tasks.add(
      TaskInput(title: 'Water the plants', due: DateTime(2026, 12, 13), repeat: TaskRepeat.daily),
    );
    final tick = await tasks.tick(id);
    expect(tick.next, DateTime(2026, 12, 16));
    final all = await tasks.tasks();
    final series = all.singleWhere((t) => t.id == id);
    final copy = all.singleWhere((t) => t.id == tick.copyId);
    expect(series.due, DateTime(2026, 12, 16));
    expect(series.isDone, isFalse);
    expect(copy.isDone, isTrue);
    expect(copy.due, DateTime(2026, 12, 13));
    expect(copy.repeat, TaskRepeat.none);
    expect(copy.repeatOf, id);
  });

  test('Undo after ticking a repeating task puts it back as it was', () async {
    final id = await tasks.add(TaskInput(title: 'Pay rent', due: now, repeat: TaskRepeat.monthly));
    final tick = await tasks.tick(id);
    await tasks.undoTick(tick);
    final all = await tasks.tasks();
    expect(all, hasLength(1));
    expect(all.single.due, DateTime(2026, 12, 15));
  });

  test('unticking a done copy makes the task due on that date again', () async {
    final id = await tasks.add(TaskInput(title: 'Gym', due: now, repeat: TaskRepeat.weekly));
    final tick = await tasks.tick(id);
    await tasks.untick(tick.copyId!);
    final all = await tasks.tasks();
    expect(all, hasLength(1));
    expect(all.single.due, DateTime(2026, 12, 15));
  });

  test('a done copy stays when its task is deleted, and unticks as a task of its own', () async {
    final id = await tasks.add(TaskInput(title: 'Gym', due: now, repeat: TaskRepeat.weekly));
    final tick = await tasks.tick(id);
    await tasks.delete(id);
    await tasks.untick(tick.copyId!);
    final copy = (await tasks.task(tick.copyId!))!;
    expect(copy.isDone, isFalse);
    expect(copy.repeatOf, isNull);
  });

  test('a monthly task keeps its own day through edits and ticks', () async {
    now = DateTime(2027, 1, 31, 9);
    final id = await tasks.add(TaskInput(title: 'Rent', due: DateTime(2027, 1, 31), repeat: TaskRepeat.monthly));
    await tasks.tick(id);
    expect((await tasks.task(id))!.due, DateTime(2027, 2, 28));
    now = DateTime(2027, 2, 28, 9);
    await tasks.tick(id);
    expect((await tasks.task(id))!.due, DateTime(2027, 3, 31));
  });

  test('delete and restore', () async {
    final id = await tasks.add(TaskInput(title: 'Book tickets', due: now, minute: 600, remind: TaskRemind.oneHour));
    final deleted = await tasks.delete(id);
    expect(await tasks.tasks(), isEmpty);
    await tasks.restore(deleted);
    final back = (await tasks.task(id))!;
    expect(back.title, 'Book tickets');
    expect(back.remind, TaskRemind.oneHour);
    await expectLater(tasks.edit('gone', TaskInput(title: 'x', due: now)), fails(PlannerFailure.notFound));
  });

  test('the lists: overdue, today with done ones, upcoming by day, completed', () async {
    await tasks.add(TaskInput(title: 'Late', due: DateTime(2026, 12, 14)));
    await tasks.add(TaskInput(title: 'Any time', due: now));
    await tasks.add(TaskInput(title: 'At six', due: now, minute: 18 * 60));
    final ticked = await tasks.add(TaskInput(title: 'Ticked', due: now, minute: 7 * 60));
    await tasks.tick(ticked);
    await tasks.add(TaskInput(title: 'Friday', due: DateTime(2026, 12, 18)));
    await tasks.add(TaskInput(title: 'Tomorrow', due: DateTime(2026, 12, 16)));
    final all = await tasks.tasks();
    expect([for (final t in TaskLists.overdue(all, now)) t.title], ['Late']);
    expect([for (final t in TaskLists.today(all, now)) t.title], ['Ticked', 'At six', 'Any time']);
    expect(
      [for (final (day, list) in TaskLists.upcoming(all, now)) '${day.day}: ${list.map((t) => t.title).join(', ')}'],
      ['16: Tomorrow', '18: Friday'],
    );
    expect([for (final t in TaskLists.completed(all)) t.title], ['Ticked']);
    expect(TaskLists.due(all, now), 3);
  });
}
