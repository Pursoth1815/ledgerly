import '../../../core/planner/planner_types.dart';
import '../../../core/travel/travel_types.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "15 Nov".
String shortDate(DateTime day) => '${day.day} ${_months[day.month - 1]}';

/// "Sun 15 Nov".
String weekdayDate(DateTime day) => '${_weekdays[day.weekday - 1]} ${shortDate(day)}';

/// "18:00", as the mockups write a task's time.
String taskTime(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// A day group's title (mockups 9 and 9b): "Today · Sun 15 Nov",
/// "Tomorrow · Mon 16 Nov" or "Fri 20 Nov".
String dayTitle(DateTime day, DateTime now) {
  final today = taskDay(now);
  if (day == today) return 'Today · ${weekdayDate(day)}';
  if (day == DateTime(today.year, today.month, today.day + 1)) return 'Tomorrow · ${weekdayDate(day)}';
  return weekdayDate(day);
}

/// "Yesterday", or "12 Nov" for an older day.
String pastDay(DateTime day, DateTime now) {
  final today = taskDay(now);
  return day == DateTime(today.year, today.month, today.day - 1) ? 'Yesterday' : shortDate(day);
}

String repeatName(TaskRepeat repeat) => switch (repeat) {
  TaskRepeat.none => 'None',
  TaskRepeat.daily => 'Daily',
  TaskRepeat.weekly => 'Weekly',
  TaskRepeat.monthly => 'Monthly',
};

String remindName(TaskRemind? remind) => switch (remind) {
  null => 'No reminder',
  TaskRemind.atTime => 'At the time',
  TaskRemind.tenMinutes => '10 min before',
  TaskRemind.oneHour => '1 hour before',
};

/// How [task] repeats. A ticked time of a repeating task is a copy that
/// does not repeat itself, so it says how its series in [all] repeats, as
/// mockup 9's ticked "Water the plants · Daily".
TaskRepeat repeatOf(Task task, Iterable<Task> all) {
  final series = task.repeatOf;
  if (series == null) return task.repeat;
  for (final other in all) {
    if (other.id == series) return other.repeat;
  }
  return TaskRepeat.none;
}

/// The line under a task in the Planner (mockups 9 and 9b), such as
/// "18:00 · reminder set", "Yesterday · monthly", "Daily" or "Any time
/// today". A task done before today says when it was done. [repeat] is
/// how it repeats ([repeatOf]).
String taskLine(Task task, DateTime now, {TaskRepeat? repeat}) {
  final today = taskDay(now);
  if (task.isDone && task.due != today) return 'Done ${pastDay(taskDay(task.doneAt!), now).toLowerCase()}';
  final repeats = repeat ?? task.repeat;
  final parts = [
    if (task.due.isBefore(today)) pastDay(task.due, now),
    if (task.minute case final minute?) taskTime(minute),
    if (task.minute != null && task.remind != null) 'reminder set',
    if (repeats != TaskRepeat.none) repeatName(repeats).toLowerCase(),
  ];
  if (parts.isEmpty) return task.due == today ? 'Any time today' : 'Any time';
  final line = parts.join(' · ');
  return line[0].toUpperCase() + line.substring(1);
}

/// The line under a task on Today's card (mockup 1): "Overdue · yesterday",
/// "Today · 18:00", "Daily" or "Today".
String todayLine(Task task, DateTime now, {TaskRepeat? repeat}) {
  final today = taskDay(now);
  final repeats = repeat ?? task.repeat;
  if (task.due.isBefore(today)) return 'Overdue · ${pastDay(task.due, now).toLowerCase()}';
  if (task.minute case final minute?) return 'Today · ${taskTime(minute)}';
  if (repeats != TaskRepeat.none) return repeatName(repeats);
  return 'Today';
}

/// A planned trip's Book by day shown among the tasks (owner, 10 Dec 2026):
/// from today until it is booked. Past Book by days are Travel's to show.
bool showsBookBy(Trip trip, DateTime now) {
  final bookBy = trip.bookBy;
  final today = taskDay(now);
  return trip.planned && bookBy != null && !taskDay(bookBy).isBefore(today) && !taskDay(trip.date).isBefore(today);
}

/// "Book CBE ticket", as the mockup's "Book Coimbatore ticket".
String bookByTitle(Trip trip) => 'Book ${trip.to} ticket';
