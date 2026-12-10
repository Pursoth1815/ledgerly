/// Notes and tasks (proposal section 8, mockups 8, 8b, 9, 9b and 9c).
library;

/// A note's six colours, in the order the colour dots show them. The
/// design system keeps the colours themselves in the same order.
enum NoteColour {
  sand('sand'),
  mint('mint'),
  sky('sky'),
  rose('rose'),
  lilac('lilac'),
  lemon('lemon');

  const NoteColour(this.db);

  final String db;

  static NoteColour fromDb(String value) => values.firstWhere((colour) => colour.db == value, orElse: () => sand);
}

/// Plain text, or a checklist of rows to tick.
enum NoteKind {
  text('text'),
  checklist('checklist');

  const NoteKind(this.db);

  final String db;

  static NoteKind fromDb(String value) => values.firstWhere((kind) => kind.db == value, orElse: () => text);
}

/// One checklist row.
class NoteItem {
  const NoteItem(this.text, {this.done = false});

  final String text;
  final bool done;

  NoteItem copyWith({String? text, bool? done}) => NoteItem(text ?? this.text, done: done ?? this.done);

  @override
  bool operator ==(Object other) => other is NoteItem && other.text == text && other.done == done;

  @override
  int get hashCode => Object.hash(text, done);
}

/// What the note sheet saves. A text note keeps [body] and no items; a
/// checklist keeps [items] and no body.
class NoteInput {
  const NoteInput({
    this.title = '',
    this.kind = NoteKind.text,
    this.body = '',
    this.items = const [],
    this.colour = NoteColour.sand,
    this.pinned = false,
  });

  final String title;
  final NoteKind kind;
  final String body;
  final List<NoteItem> items;
  final NoteColour colour;
  final bool pinned;

  /// No title, no words and no rows with words: nothing to keep.
  bool get isEmpty =>
      title.trim().isEmpty &&
      (kind == NoteKind.text ? body.trim().isEmpty : items.every((item) => item.text.trim().isEmpty));
}

/// A saved note.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.kind,
    required this.body,
    required this.items,
    required this.colour,
    required this.pinned,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final NoteKind kind;
  final String body;
  final List<NoteItem> items;
  final NoteColour colour;
  final bool pinned;

  /// Local time.
  final DateTime createdAt;

  /// When it was last edited, in local time; pinning does not count.
  final DateTime updatedAt;

  bool get isChecklist => kind == NoteKind.checklist;

  /// The rows not ticked yet.
  int get itemsLeft => items.where((item) => !item.done).length;

  NoteInput get input => NoteInput(title: title, kind: kind, body: body, items: items, colour: colour, pinned: pinned);
}

/// How often a task comes back once ticked.
enum TaskRepeat {
  none('none'),
  daily('daily'),
  weekly('weekly'),
  monthly('monthly');

  const TaskRepeat(this.db);

  final String db;

  static TaskRepeat fromDb(String value) => values.firstWhere((repeat) => repeat.db == value, orElse: () => none);
}

/// When a task with a time reminds you (mockup 9c). The notification comes
/// in Phase 7, part 3.
enum TaskRemind {
  atTime('at_time', 0),
  tenMinutes('10_min', 10),
  oneHour('1_hour', 60);

  const TaskRemind(this.db, this.minutesBefore);

  final String db;
  final int minutesBefore;

  static TaskRemind? fromDb(String? value) => values.where((remind) => remind.db == value).firstOrNull;
}

/// [day] at local midnight.
DateTime taskDay(DateTime day) => DateTime(day.year, day.month, day.day);

/// [day] of [month] in [year], or that month's last day when it is shorter.
/// [month] may run past 12.
DateTime _dayInMonth(int year, int month, int day) {
  final last = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day > last ? last : day);
}

/// The date a repeating task comes back on once ticked (owner, 10 Dec
/// 2026). It is counted from the date it was due, not the day it is ticked,
/// and is always after [today]: missed days do not pile up, and ticking it
/// early moves it on from its own date. A monthly task keeps its own day,
/// [monthDay], so the 31st falls on a shorter month's last day and comes
/// back to the 31st after.
DateTime nextTaskDate(TaskRepeat repeat, DateTime due, DateTime today, {int? monthDay}) {
  assert(repeat != TaskRepeat.none, 'only a repeating task comes back');
  final start = taskDay(due);
  final now = taskDay(today);
  final anchor = monthDay ?? start.day;
  var step = 1;
  while (true) {
    final next = switch (repeat) {
      TaskRepeat.daily => DateTime(start.year, start.month, start.day + step),
      TaskRepeat.weekly => DateTime(start.year, start.month, start.day + 7 * step),
      TaskRepeat.monthly || TaskRepeat.none => _dayInMonth(start.year, start.month + step, anchor),
    };
    if (next.isAfter(now)) return next;
    step++;
  }
}

/// What the task sheet saves.
class TaskInput {
  const TaskInput({
    required this.title,
    required this.due,
    this.details = '',
    this.minute,
    this.remind,
    this.repeat = TaskRepeat.none,
  });

  final String title;
  final String details;

  /// The day it is due; only the date counts.
  final DateTime due;

  /// Minutes after midnight; null for any time that day.
  final int? minute;

  /// Kept only with a [minute].
  final TaskRemind? remind;
  final TaskRepeat repeat;
}

/// A saved task: open, or done.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.details,
    required this.due,
    required this.minute,
    required this.remind,
    required this.repeat,
    required this.doneAt,
    required this.repeatOf,
    required this.createdAt,
    this.monthDay,
  });

  final String id;
  final String title;
  final String details;

  /// Local midnight.
  final DateTime due;
  final int? minute;
  final TaskRemind? remind;
  final TaskRepeat repeat;

  /// A monthly task's own day of the month.
  final int? monthDay;

  /// When it was ticked, local time; null while open.
  final DateTime? doneAt;

  /// The repeating task a done copy came from.
  final String? repeatOf;
  final DateTime createdAt;

  bool get isDone => doneAt != null;

  TaskInput get input =>
      TaskInput(title: title, details: details, due: due, minute: minute, remind: remind, repeat: repeat);
}

/// What ticking a task did, so Undo can take it back. For a repeating task,
/// [copyId] is its done copy and [next] the date it moved to.
class TaskTick {
  const TaskTick({required this.taskId, this.copyId, this.previousDue, this.next});

  final String taskId;
  final String? copyId;
  final DateTime? previousDue;
  final DateTime? next;
}

/// The tasks in the order the Planner and Today show them (mockups 9 and
/// 9b): overdue, today and the days after; done ones in Completed.
abstract final class TaskLists {
  /// Open tasks due before today, oldest first.
  static List<Task> overdue(List<Task> tasks, DateTime now) {
    final today = taskDay(now);
    return _sorted([
      for (final task in tasks)
        if (!task.isDone && task.due.isBefore(today)) task,
    ]);
  }

  /// Tasks due today, done ones too, so a ticked task stays in place until
  /// the day ends.
  static List<Task> today(List<Task> tasks, DateTime now) {
    final today = taskDay(now);
    return _sorted([
      for (final task in tasks)
        if (task.due == today) task,
    ]);
  }

  /// Open tasks due after today, by day.
  static List<(DateTime, List<Task>)> upcoming(List<Task> tasks, DateTime now) {
    final today = taskDay(now);
    final days = <DateTime, List<Task>>{};
    for (final task in _sorted([
      for (final task in tasks)
        if (!task.isDone && task.due.isAfter(today)) task,
    ])) {
      (days[task.due] ??= []).add(task);
    }
    return [for (final entry in days.entries) (entry.key, entry.value)];
  }

  /// Done tasks, the last ticked first.
  static List<Task> completed(List<Task> tasks) => [
    for (final task in tasks)
      if (task.isDone) task,
  ]..sort((a, b) => b.doneAt!.compareTo(a.doneAt!));

  /// How many overdue and today's tasks are still open.
  static int due(List<Task> tasks, DateTime now) =>
      overdue(tasks, now).length + today(tasks, now).where((task) => !task.isDone).length;

  /// By day, then by time with any time last, then as they were added.
  static List<Task> _sorted(List<Task> tasks) => tasks
    ..sort((a, b) {
      final day = a.due.compareTo(b.due);
      if (day != 0) return day;
      final (am, bm) = (a.minute, b.minute);
      if (am != bm) {
        if (am == null) return 1;
        if (bm == null) return -1;
        return am.compareTo(bm);
      }
      return a.createdAt.compareTo(b.createdAt);
    });
}
