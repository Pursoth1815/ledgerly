import 'dart:async';

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../background/background_job.dart';
import '../database/app_database.dart';
import '../errors/app_exception.dart';
import '../planner/planner_types.dart';
import '../planner/tasks_engine.dart';
import '../platform/journey_platform.dart';
import '../platform/platform_api.g.dart';
import '../settings/task_reminder_setting.dart';
import '../travel/travel_types.dart';

part 'task_reminders.g.dart';

final _log = Logger('core.task_reminders');

/// How many days of daily summaries are sent ahead, so they still come
/// while Loopd stays closed. Any change to the tasks sends them again.
const summaryDaysAhead = 7;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _time(int minute) => '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// A short, stable fingerprint of [text] (FNV-1a), with no ":" in it, so it
/// fits in a Done button's payload.
String _fingerprint(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// [at], or 07:00 when it falls in quiet hours (22:00 to 07:00): a task
/// reminder then waits for the morning (owner, 11 Dec 2026).
DateTime holdForQuietHours(DateTime at) {
  final minute = at.hour * 60 + at.minute;
  if (minute >= TaskReminderSettings.quietFrom) {
    return DateTime(at.year, at.month, at.day + 1, 0, TaskReminderSettings.quietUntil);
  }
  if (minute < TaskReminderSettings.quietUntil) {
    return DateTime(at.year, at.month, at.day, 0, TaskReminderSettings.quietUntil);
  }
  return at;
}

/// When [task]'s reminder comes: its time less the lead it chose, held for
/// quiet hours when they are on. Null for a task done, or with no time or
/// no reminder.
DateTime? reminderAt(Task task, {required bool quietHours}) {
  final minute = task.minute;
  final remind = task.remind;
  if (task.isDone || minute == null || remind == null) return null;
  final at = DateTime(task.due.year, task.due.month, task.due.day, 0, minute - remind.minutesBefore);
  return quietHours ? holdForQuietHours(at) : at;
}

/// "Due today at 18:00", "Due tomorrow at 00:30", or for one held to the
/// morning, "Was due yesterday at 23:00", said on the day it comes.
String _dueText(Task task, DateTime at) {
  final time = _time(task.minute!);
  final day = taskDay(at);
  if (task.due == day) return 'Due today at $time';
  if (task.due == DateTime(day.year, day.month, day.day + 1)) return 'Due tomorrow at $time';
  if (task.due == DateTime(day.year, day.month, day.day - 1)) return 'Was due yesterday at $time';
  final date = '${task.due.day} ${_months[task.due.month - 1]}';
  return task.due.isBefore(day) ? 'Was due $date at $time' : 'Due $date at $time';
}

String _capital(String text) => text[0].toUpperCase() + text.substring(1);

/// The reminder of [task] (10g's preview), or null when it has none. A
/// payment says its amount: "₹859 due today".
TaskNotice? taskNotice(Task task, {required bool quietHours}) {
  final at = reminderAt(task, quietHours: quietHours);
  if (at == null) return null;
  final details = task.details.trim();
  // Past midnight only when quiet hours held it to the morning.
  final due = task.isPayment
      ? '${_capital(task.amountText)} ${task.due == taskDay(at) ? 'due today' : 'was due yesterday'}'
      : _dueText(task, at);
  final text = [due, if (details.isNotEmpty) details].join('\n');
  final date = dayKey(at);
  final minute = at.hour * 60 + at.minute;
  return TaskNotice(
    taskId: task.id,
    date: date,
    minute: minute,
    title: task.title,
    text: text,
    version: _fingerprint('${task.title}\u0001$text\u0001$date\u0001$minute'),
    isPayment: task.isPayment,
  );
}

/// Every open task's reminder. Reminders off, none.
List<TaskNotice> taskNotices(List<Task> tasks, TaskReminderSettings settings) => [
  if (settings.on)
    for (final task in tasks) ?taskNotice(task, quietHours: settings.quietHours),
];

/// The daily summary for each of the next [summaryDaysAhead] days that has
/// anything overdue or due (10g): "3 tasks today · 1 overdue", then the
/// tasks, overdue first. Days ahead are worked out from the tasks as they
/// are now: a task not ticked by then is overdue then. Payments are left
/// out: each has its own reminder, or none. Off, none.
List<TaskSummaryNotice> summaryNotices(List<Task> tasks, TaskReminderSettings settings, DateTime now) {
  if (!settings.on || !settings.summary) return const [];
  final today = taskDay(now);
  return [
    for (var offset = 0; offset < summaryDaysAhead; offset++)
      ?_summary(tasks, DateTime(today.year, today.month, today.day + offset), settings.summaryMinute),
  ];
}

TaskSummaryNotice? _summary(List<Task> tasks, DateTime day, int minute) {
  final overdue = TaskLists.overdue(tasks, day);
  final due = [
    for (final task in TaskLists.today(tasks, day))
      if (!task.isDone) task,
  ];
  if (overdue.isEmpty && due.isEmpty) return null;
  String count(int n, String one) => n == 1 ? '1 $one' : '$n ${one}s';
  final title = switch ((due.length, overdue.length)) {
    (0, final late) => count(late, 'overdue task'),
    (final now, 0) => '${count(now, 'task')} today',
    (final now, final late) => '${count(now, 'task')} today · $late overdue',
  };
  final names = [
    for (final task in overdue) '${task.title} (overdue)',
    for (final task in due) task.minute == null ? task.title : '${task.title} · ${_time(task.minute!)}',
  ];
  const shown = 6;
  final lines = names.length <= shown ? names : [...names.take(shown - 1), '+ ${names.length - shown + 1} more'];
  final text = lines.join('\n');
  final date = dayKey(day);
  return TaskSummaryNotice(
    date: date,
    minute: minute,
    title: title,
    text: text,
    version: _fingerprint('$title\u0001$text\u0001$minute'),
  );
}

/// Keeps Kotlin's task reminders and daily summaries the same as the tasks
/// and the Task reminders settings (ADR 0008), as the card bills' do: every
/// change sends them all again. Kotlin sets the alarm clocks and shows them,
/// even while Loopd is closed.
class TaskReminders {
  TaskReminders(this._platform, this._tasks, this._settings, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final JourneyPlatform _platform;
  final TasksEngine _tasks;
  final TaskReminderSettingStore _settings;
  final DateTime Function() _clock;
  final List<StreamSubscription<void>> _watching = [];
  String? _sent;
  bool _busy = false;
  bool _again = false;

  /// Starts watching; again does nothing.
  void start() {
    if (_watching.isNotEmpty) return;
    void onError(Object error) => _log.warning('watch_failed type=${error.runtimeType}');
    _watching
      ..add(_tasks.watchTasks().listen((_) => unawaited(refresh()), onError: onError))
      ..add(_settings.watch().listen((_) => unawaited(refresh()), onError: onError));
  }

  /// Sends them again, such as when Loopd comes back on a new day.
  Future<void> refresh() async {
    if (!_platform.isAvailable) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        final tasks = await _tasks.tasks();
        final settings = await _settings.load();
        await _send(taskNotices(tasks, settings), summaryNotices(tasks, settings, _clock()), settings);
      } while (_again);
    } on Object catch (error) {
      _log.warning('tasks_failed type=${error.runtimeType}');
    } finally {
      _busy = false;
    }
  }

  Future<void> _send(List<TaskNotice> tasks, List<TaskSummaryNotice> summaries, TaskReminderSettings settings) async {
    final key = [
      for (final notice in tasks) '${notice.taskId}:${notice.version}',
      for (final notice in summaries) '${notice.date}:${notice.version}',
      '${settings.snooze.inMinutes}:${settings.quietHours}',
    ].join(',');
    if (key == _sent) return;
    _sent = key;
    try {
      await _platform.syncTasks(
        tasks,
        summaries,
        snoozeMinutes: settings.snooze.inMinutes,
        quietHours: settings.quietHours,
      );
    } on Object catch (error) {
      _sent = null;
      _log.warning('sync_failed type=${error.runtimeType}');
    }
  }

  Future<void> stop() async {
    for (final watching in _watching) {
      await watching.cancel();
    }
    _watching.clear();
    _sent = null;
  }
}

/// Done on a task reminder, as the job gets it: `done:<task id>:<version>`.
/// Random ids and codes only.
class TaskCommand {
  const TaskCommand(this.taskId, this.version);

  final String taskId;
  final String version;

  /// Null when [payload] is not one.
  static TaskCommand? parse(String? payload) {
    final parts = payload?.split(':');
    if (parts == null || parts.length != 3 || parts[0] != 'done' || parts[1].isEmpty || parts[2].isEmpty) return null;
    return TaskCommand(parts[1], parts[2]);
  }
}

/// The background job a task reminder's Done starts (ADR 0013): ticks the
/// task, as ticking it in Loopd does, then sends the reminders again, so a
/// repeating task's next one is set. A Done for a task changed or ticked
/// since does nothing: running it twice is safe.
class TaskActionJob implements BackgroundJob {
  TaskActionJob(this._tasks, this._settings, this._reminders);

  final TasksEngine _tasks;
  final TaskReminderSettingStore _settings;
  final TaskReminders _reminders;

  @override
  String get kind => 'task.act';

  @override
  Future<JobResult> run(JobRun run) async {
    final command = TaskCommand.parse(run.payload);
    if (command == null) return JobResult(outcome: JobOutcome.failed, detail: 'reason=bad_payload');
    final settings = await _settings.load();
    final task = await _tasks.task(command.taskId);
    final current = task == null ? null : taskNotice(task, quietHours: settings.quietHours);
    var ticked = false;
    // A payment has no Done, and is never ticked.
    if (task != null && !task.isPayment && current?.version == command.version) {
      try {
        await _tasks.tick(task.id);
        ticked = true;
      } on PlannerException catch (error) {
        _log.warning('tick_failed code=${error.code}');
      }
    }
    await _reminders.refresh();
    return JobResult(outcome: JobOutcome.done, detail: 'ticked=$ticked');
  }
}

/// The reminders for an engine that has only the database (the headless one).
TaskReminders taskRemindersFor(AppDatabase database) =>
    TaskReminders(PigeonJourneyPlatform(), TasksEngine(database), TaskReminderSettingStore(database));

/// The job for an engine that has only the database (the headless one).
TaskActionJob taskActionJobFor(AppDatabase database) =>
    TaskActionJob(TasksEngine(database), TaskReminderSettingStore(database), taskRemindersFor(database));

@Riverpod(keepAlive: true)
TaskReminders taskReminders(Ref ref) {
  final reminders = TaskReminders(
    ref.watch(journeyPlatformProvider),
    ref.watch(tasksEngineProvider),
    TaskReminderSettingStore(ref.watch(appDatabaseProvider)),
  );
  ref.onDispose(reminders.stop);
  return reminders;
}
