import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/background/background_job.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/reminders/task_reminders.dart';
import 'package:loopd/core/settings/task_reminder_setting.dart';

import '../../support/fake_journey_platform.dart';

/// Task reminders and the daily summary (Phase 7, part 3, mockup 10g).
/// Titles are made up. Today is Tue 15 Dec 2026.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final today = DateTime(2026, 12, 15);
  DateTime day(int offset) => DateTime(2026, 12, 15 + offset);

  Task task({
    String id = 'a1',
    String title = 'Call electrician',
    DateTime? due,
    int? minute = 18 * 60,
    TaskRemind? remind = TaskRemind.atTime,
    String details = '',
    DateTime? doneAt,
    TaskRepeat repeat = TaskRepeat.none,
    int? amountPaise,
  }) => Task(
    id: id,
    title: title,
    details: details,
    due: due ?? today,
    minute: minute,
    remind: remind,
    repeat: repeat,
    doneAt: doneAt,
    repeatOf: null,
    createdAt: DateTime(2026, 12, 1),
    amountPaise: amountPaise,
  );

  group('when a reminder comes', () {
    test('its time less the lead; none without a time, a reminder, or once done', () {
      expect(reminderAt(task(), quietHours: false), DateTime(2026, 12, 15, 18));
      expect(reminderAt(task(remind: TaskRemind.tenMinutes), quietHours: false), DateTime(2026, 12, 15, 17, 50));
      expect(
        reminderAt(task(minute: 30, remind: TaskRemind.oneHour), quietHours: false),
        DateTime(2026, 12, 14, 23, 30),
      );
      expect(reminderAt(task(minute: null), quietHours: false), isNull);
      expect(reminderAt(task(remind: null), quietHours: false), isNull);
      expect(reminderAt(task(doneAt: DateTime(2026, 12, 15, 9)), quietHours: false), isNull);
    });

    test('quiet hours hold one between 22:00 and 07:00 until 07:00 (owner, 11 Dec 2026)', () {
      expect(holdForQuietHours(DateTime(2026, 12, 15, 22)), DateTime(2026, 12, 16, 7));
      expect(holdForQuietHours(DateTime(2026, 12, 15, 23, 30)), DateTime(2026, 12, 16, 7));
      expect(holdForQuietHours(DateTime(2026, 12, 15, 6, 59)), DateTime(2026, 12, 15, 7));
      expect(holdForQuietHours(DateTime(2026, 12, 15, 7)), DateTime(2026, 12, 15, 7));
      expect(holdForQuietHours(DateTime(2026, 12, 15, 21, 59)), DateTime(2026, 12, 15, 21, 59));
      expect(reminderAt(task(minute: 23 * 60), quietHours: true), DateTime(2026, 12, 16, 7));
    });
  });

  group('a payment (Phase 12, part 1)', () {
    test('says its amount, and that it is a payment', () {
      final notice = taskNotice(
        task(title: 'Skytel recharge', minute: paymentMinute, amountPaise: 85900),
        quietHours: false,
      )!;
      expect((notice.date, notice.minute), ('2026-12-15', 9 * 60));
      expect(notice.text, '₹859 due today');
      expect(notice.isPayment, isTrue);
      expect(taskNotice(task(), quietHours: false)!.isPayment, isFalse);
    });

    test('closed or with no reminder, it does not notify', () {
      expect(taskNotice(task(amountPaise: 85900, doneAt: DateTime(2026, 12, 15, 8)), quietHours: false), isNull);
      expect(taskNotice(task(amountPaise: 85900, minute: null, remind: null), quietHours: false), isNull);
    });

    test('is not in the daily summary, which counts tasks', () {
      const settings = TaskReminderSettings(summary: true);
      final notices = summaryNotices([task(), task(id: 'a2', amountPaise: 85900)], settings, today);
      expect(notices.first.title, '1 task today');
      expect(notices.first.text, isNot(contains('859')));
    });
  });

  group('what a reminder says', () {
    test('the task, when it is due, and its details', () {
      final notice = taskNotice(task(details: 'Kitchen light'), quietHours: false)!;
      expect(notice.taskId, 'a1');
      expect(notice.date, '2026-12-15');
      expect(notice.minute, 18 * 60);
      expect(notice.title, 'Call electrician');
      expect(notice.text, 'Due today at 18:00\nKitchen light');
      expect(notice.version, isNot(contains(':')), reason: 'it goes in the Done payload');
    });

    test('tomorrow, or yesterday when quiet hours held it to the morning', () {
      expect(
        taskNotice(task(minute: 30, remind: TaskRemind.oneHour), quietHours: false)!.text,
        'Due tomorrow at 00:30',
      );
      expect(taskNotice(task(minute: 23 * 60), quietHours: true)!.text, 'Was due yesterday at 23:00');
    });

    test('a changed task has a new version', () {
      final a = taskNotice(task(), quietHours: false)!;
      expect(taskNotice(task(), quietHours: false)!.version, a.version);
      expect(taskNotice(task(title: 'Call the electrician'), quietHours: false)!.version, isNot(a.version));
      expect(taskNotice(task(minute: 19 * 60), quietHours: false)!.version, isNot(a.version));
    });

    test('reminders off, none', () {
      expect(taskNotices([task()], const TaskReminderSettings(on: false)), isEmpty);
      expect(taskNotices([task(), task(id: 'b2', remind: null)], const TaskReminderSettings()), hasLength(1));
    });
  });

  group('the daily summary', () {
    const on = TaskReminderSettings(summary: true, summaryMinute: 8 * 60);

    test('off, or with reminders off, none', () {
      expect(summaryNotices([task()], const TaskReminderSettings(), today), isEmpty);
      expect(summaryNotices([task()], on.copyWith(on: false), today), isEmpty);
    });

    test('each of the next seven days with something to do, overdue first', () {
      final tasks = [
        task(id: 'old', title: 'Pay electricity bill', due: day(-1), minute: null, remind: null),
        task(),
        task(id: 'water', title: 'Water the plants', minute: null, remind: null, repeat: TaskRepeat.daily),
        task(id: 'pack', title: 'Pack for the trip', due: day(2), minute: 20 * 60),
        task(id: 'done', title: 'Renew bike insurance', doneAt: DateTime(2026, 12, 15, 8)),
      ];
      final summaries = summaryNotices(tasks, on, DateTime(2026, 12, 15, 9));
      expect(summaries.map((s) => s.date), [
        for (var i = 0; i < 7; i++) '2026-12-${15 + i}',
      ], reason: 'from tomorrow the open ones are overdue');
      final first = summaries.first;
      expect(first.minute, 8 * 60);
      expect(first.title, '2 tasks today · 1 overdue');
      expect(first.text, 'Pay electricity bill (overdue)\nCall electrician · 18:00\nWater the plants');
      expect(summaries[1].title, '3 overdue tasks');
      expect(summaries[2].title, '1 task today · 3 overdue');
    });

    test('nothing to do, no summary; a long list ends with how many more', () {
      expect(summaryNotices(const [], on, today), isEmpty);
      final many = [for (var i = 0; i < 9; i++) task(id: 't$i', title: 'Task $i', minute: null, remind: null)];
      final text = summaryNotices(many, on, today).first.text.split('\n');
      expect(text, hasLength(6));
      expect(text.last, '+ 4 more');
    });
  });

  group('with the database', () {
    late AppDatabase db;
    late TasksEngine tasks;
    late TaskReminderSettingStore settings;
    late FakeJourneyPlatform platform;
    late TaskReminders reminders;
    var now = DateTime(2026, 12, 15, 9);

    setUp(() {
      now = DateTime(2026, 12, 15, 9);
      db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      tasks = TasksEngine(db, clock: () => now);
      settings = TaskReminderSettingStore(db);
      platform = FakeJourneyPlatform();
      reminders = TaskReminders(platform, tasks, settings, clock: () => now);
    });
    tearDown(() async {
      await reminders.stop();
      await db.close();
    });

    test('settings are kept, with the defaults until changed', () async {
      expect(await settings.load(), const TaskReminderSettings());
      const changed = TaskReminderSettings(
        on: false,
        lead: TaskRemind.oneHour,
        snooze: Duration(minutes: 10),
        summary: true,
        summaryMinute: 21 * 60,
        summaryAsked: true,
        quietHours: true,
      );
      await settings.save(changed);
      expect(await settings.load(), changed);
    });

    test('sends the reminders and the snooze rules, again after each change, once each', () async {
      await tasks.add(TaskInput(title: 'Call electrician', due: today, minute: 18 * 60, remind: TaskRemind.atTime));
      await reminders.refresh();
      await reminders.refresh();
      expect(platform.tasksSynced, hasLength(1), reason: 'nothing changed');
      final sent = platform.tasksSynced.single;
      expect(sent.tasks.single.title, 'Call electrician');
      expect(sent.summaries, isEmpty);
      expect(sent.snoozeMinutes, 30);
      expect(sent.quietHours, isFalse);

      await settings.save(const TaskReminderSettings(quietHours: true, snooze: Duration(hours: 1), summary: true));
      await reminders.refresh();
      expect(platform.tasksSynced.last.snoozeMinutes, 60);
      expect(platform.tasksSynced.last.quietHours, isTrue);
      expect(platform.tasksSynced.last.summaries, isNotEmpty);

      await settings.save(const TaskReminderSettings(on: false));
      await reminders.refresh();
      expect(platform.tasksSynced.last.tasks, isEmpty);
      expect(platform.tasksSynced.last.summaries, isEmpty);
    });

    test('watching, a new task is sent by itself', () async {
      reminders.start();
      await pumpEventQueue();
      await tasks.add(TaskInput(title: 'Pay rent', due: today, minute: 20 * 60, remind: TaskRemind.tenMinutes));
      await pumpEventQueue(times: 50);
      expect(platform.tasksSynced.last.tasks.single.minute, 19 * 60 + 50);
    });

    test('Done ticks the task and sends its next reminder; a stale Done does nothing', () async {
      final id = await tasks.add(
        TaskInput(
          title: 'Water the plants',
          due: today,
          minute: 18 * 60,
          remind: TaskRemind.atTime,
          repeat: TaskRepeat.daily,
        ),
      );
      final job = TaskActionJob(tasks, settings, reminders);
      final version = taskNotice((await tasks.task(id))!, quietHours: false)!.version;

      final stale = await job.run(JobRun(runId: 'r0', attempt: 0, payload: 'done:$id:00000000'));
      expect(stale.detail, 'ticked=false');
      expect((await tasks.task(id))!.due, today);

      final result = await job.run(JobRun(runId: 'r1', attempt: 0, payload: 'done:$id:$version'));
      expect(result.outcome, JobOutcome.done);
      expect(result.detail, 'ticked=true');
      expect((await tasks.task(id))!.due, day(1));
      expect(platform.tasksSynced.last.tasks.single.date, '2026-12-16');

      // The same tap again: the task has moved on, so nothing more.
      await job.run(JobRun(runId: 'r2', attempt: 1, payload: 'done:$id:$version'));
      expect((await tasks.task(id))!.due, day(1));
      expect((await tasks.tasks()).where((t) => t.isDone), hasLength(1));
    });

    test('a bad payload fails without touching anything', () async {
      final job = TaskActionJob(tasks, settings, reminders);
      expect((await job.run(JobRun(runId: 'r', attempt: 0, payload: 'snooze:x:y'))).outcome, JobOutcome.failed);
      expect(TaskCommand.parse(null), isNull);
      expect(TaskCommand.parse('done::v'), isNull);
      expect(TaskCommand.parse('done:a1:v')?.taskId, 'a1');
    });
  });
}
