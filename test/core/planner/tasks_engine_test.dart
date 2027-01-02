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

    // Phase 12, part 1.
    test('yearly: 29 Feb falls on 28 Feb, and comes back in a leap year', () {
      var due = DateTime(2028, 2, 29);
      final dates = <DateTime>[];
      for (var i = 0; i < 4; i++) {
        due = nextTaskDate(TaskRepeat.yearly, due, due, monthDay: 29);
        dates.add(due);
      }
      expect(dates, [DateTime(2029, 2, 28), DateTime(2030, 2, 28), DateTime(2031, 2, 28), DateTime(2032, 2, 29)]);
    });

    test('every 2 months keeps the 31st through short months', () {
      var due = DateTime(2026, 12, 31);
      final dates = <DateTime>[];
      for (var i = 0; i < 4; i++) {
        due = nextTaskDate(TaskRepeat.months, due, due, monthDay: 31, every: 2);
        dates.add(due);
      }
      expect(dates, [DateTime(2027, 2, 28), DateTime(2027, 4, 30), DateTime(2027, 6, 30), DateTime(2027, 8, 31)]);
    });

    test('every 84 days counts from the due date, or from a later day', () {
      final due = DateTime(2026, 12, 15);
      expect(nextTaskDate(TaskRepeat.days, due, due, every: 84), DateTime(2027, 3, 9));
      expect(nextTaskDate(TaskRepeat.days, due, DateTime(2026, 12, 10), every: 84), DateTime(2027, 3, 9));
      expect(nextTaskDate(TaskRepeat.days, due, DateTime(2026, 12, 20), every: 84), DateTime(2027, 3, 14));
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

  test('changing only the words of a task due on a short month keeps its 31st', () async {
    now = DateTime(2027, 1, 31, 9);
    final id = await tasks.add(TaskInput(title: 'Rent', due: DateTime(2027, 1, 31), repeat: TaskRepeat.monthly));
    await tasks.tick(id);
    await tasks.edit(id, TaskInput(title: 'House rent', due: DateTime(2027, 2, 28), repeat: TaskRepeat.monthly));
    expect((await tasks.task(id))!.monthDay, 31);
    // A new date is its new day.
    await tasks.edit(id, TaskInput(title: 'House rent', due: DateTime(2027, 2, 5), repeat: TaskRepeat.monthly));
    expect((await tasks.task(id))!.monthDay, 5);
  });

  test('a task ticked every 10 days counts from the day it was ticked when late', () async {
    final id = await tasks.add(
      TaskInput(title: 'Clean the filter', due: DateTime(2026, 12, 12), repeat: TaskRepeat.days, every: 10),
    );
    expect((await tasks.tick(id)).next, DateTime(2026, 12, 25));
  });

  group('payments', () {
    Future<String> payment({
      DateTime? due,
      TaskRepeat repeat = TaskRepeat.monthly,
      int every = 1,
      TaskRemind? remind = TaskRemind.atTime,
      int? minute,
    }) => tasks.add(
      TaskInput(
        title: 'Skytel recharge',
        due: due ?? now,
        repeat: repeat,
        every: every,
        amountPaise: 85900,
        remind: remind,
        minute: minute,
      ),
    );

    test('reminds on its day at 09:00, at a chosen time, or not at all', () async {
      final plain = (await tasks.task(await payment()))!;
      expect((plain.minute, plain.remind), (9 * 60, TaskRemind.atTime));
      final evening = (await tasks.task(await payment(minute: 18 * 60, remind: TaskRemind.oneHour)))!;
      expect((evening.minute, evening.remind), (18 * 60, TaskRemind.atTime));
      final off = (await tasks.task(await payment(minute: 18 * 60, remind: null)))!;
      expect((off.minute, off.remind), (null, null));
    });

    test('is never ticked', () async {
      final id = await payment();
      await expectLater(tasks.tick(id), fails(PlannerFailure.isPayment));
      expect((await tasks.tasks()).single.isDone, isFalse);
    });

    test('Skip moves it one time on and leaves a skipped copy; Undo takes it back', () async {
      final id = await payment(due: DateTime(2026, 12, 31));
      final skipped = await tasks.skip(id);
      expect(skipped.next, DateTime(2027, 1, 31));
      final copy = (await tasks.task(skipped.copyId!))!;
      expect((copy.isDone, copy.isSkipped, copy.due), (true, true, DateTime(2026, 12, 31)));
      await tasks.undoTick(skipped);
      final all = await tasks.tasks();
      expect(all, hasLength(1));
      expect(all.single.due, DateTime(2026, 12, 31));
    });

    test('Skip on every 84 days counts from the due date, even when late', () async {
      final id = await payment(due: DateTime(2026, 12, 1), repeat: TaskRepeat.days, every: 84);
      expect((await tasks.skip(id)).next, DateTime(2027, 2, 23));
    });

    test('Skip closes one that does not repeat, and Undo opens it', () async {
      final id = await payment(repeat: TaskRepeat.none);
      final skipped = await tasks.skip(id);
      expect((await tasks.task(id))!.isSkipped, isTrue);
      await tasks.undoTick(skipped);
      expect((await tasks.task(id))!.isDone, isFalse);
    });

    test('Stop keeps it once, and Undo brings back the repeat with its day', () async {
      final id = await payment(due: DateTime(2026, 12, 31), repeat: TaskRepeat.months, every: 2);
      await tasks.skip(id);
      expect((await tasks.task(id))!.due, DateTime(2027, 2, 28));
      final before = await tasks.stopRepeating(id);
      final stopped = (await tasks.task(id))!;
      expect((stopped.repeat, stopped.due), (TaskRepeat.none, DateTime(2027, 2, 28)));
      await tasks.undoStop(before);
      final back = (await tasks.task(id))!;
      expect((back.repeat, back.every, back.monthDay), (TaskRepeat.months, 2, 31));
    });

    test('a second missed month still shows after the first is closed', () async {
      now = DateTime(2027, 2, 10, 9);
      final id = await payment(due: DateTime(2026, 12, 5));
      expect((await tasks.skip(id)).next, DateTime(2027, 1, 5));
    });

    test('deleted and restored with everything it had', () async {
      final id = await payment(repeat: TaskRepeat.days, every: 84);
      await tasks.linkExpense(id);
      final deleted = await tasks.delete(id);
      await tasks.restore(deleted);
      final back = (await tasks.task(id))!;
      expect((back.amountPaise, back.every, back.repeat), (85900, 84, TaskRepeat.days));
      expect(back.expenseId, deleted.expenseId);
    });

    test('the lists keep payments and tasks apart', () async {
      await payment(due: DateTime(2026, 12, 14));
      await payment(due: DateTime(2026, 12, 11));
      await payment();
      await payment(due: DateTime(2026, 12, 16));
      await tasks.add(TaskInput(title: 'Call electrician', due: now));
      final all = await tasks.tasks();
      expect([for (final t in TaskLists.notSeen(all, now)) t.due.day], [11, 14]);
      expect(TaskLists.toPay(all, now), hasLength(1));
      expect(TaskLists.toPayTomorrow(all, now), hasLength(1));
      expect(TaskLists.overdue(all, now), isEmpty);
      expect([for (final t in TaskLists.today(all, now)) t.title], ['Call electrician']);
      expect(TaskLists.due(all, now), 4);
    });

    test(
      'the next 30 days: today counts, day 31 does not, a missed date does not, a weekly one counts each time',
      () async {
        await payment(due: DateTime(2026, 12, 15), repeat: TaskRepeat.none);
        await payment(due: DateTime(2027, 1, 13), repeat: TaskRepeat.none);
        await payment(due: DateTime(2027, 1, 14), repeat: TaskRepeat.none);
        await payment(due: DateTime(2026, 12, 11));
        await payment(due: DateTime(2026, 12, 18), repeat: TaskRepeat.weekly);
        final ahead = TaskLists.paymentsAhead(await tasks.tasks(), now);
        expect(
          [for (final (day, _) in ahead) '${day.day}/${day.month}'],
          ['15/12', '18/12', '25/12', '1/1', '8/1', '11/1', '13/1'],
        );
      },
    );
  });

  test('a payment paid early stays ticked until its due day is over; a skipped one does not', () async {
    Future<String> add(String title, DateTime due) =>
        tasks.add(TaskInput(title: title, due: due, repeat: TaskRepeat.monthly, amountPaise: 85900));
    final paid = await add('Lakenet', DateTime(2026, 12, 18));
    await tasks.pay(paid, paidOn: now, categoryId: 'category-bills', paidPaise: 86000, expenseId: 'e1');
    await tasks.skip(await add('Lakeflix', DateTime(2026, 12, 19)));
    final all = await tasks.tasks();
    List<String> ticked(DateTime day) => [
      for (final task in TaskLists.paidAhead(all, day)) '${task.title} ${task.due.day} ${task.shownPaise}',
    ];
    expect(ticked(now), ['Lakenet 18 86000']);
    expect(ticked(DateTime(2026, 12, 18, 23)), ['Lakenet 18 86000']);
    expect(ticked(DateTime(2026, 12, 19)), isEmpty);
    expect(TaskLists.paymentsAhead(all, now), isEmpty, reason: 'both moved to January');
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
    expect([for (final t in TaskLists.later(all, now)) t.title], ['Tomorrow', 'Friday']);
    expect([for (final t in TaskLists.completed(all)) t.title], ['Ticked']);
    expect(TaskLists.due(all, now), 3);
  });
}
