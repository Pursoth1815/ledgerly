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

/// "Monthly", or "Every 84 days" for a counted one of [every].
String repeatName(TaskRepeat repeat, {int every = 1}) => switch (repeat) {
  TaskRepeat.none => 'None',
  TaskRepeat.daily => 'Daily',
  TaskRepeat.weekly => 'Weekly',
  TaskRepeat.monthly => 'Monthly',
  TaskRepeat.yearly => 'Yearly',
  TaskRepeat.days => every == 1 ? 'Every day' : 'Every $every days',
  TaskRepeat.months => every == 1 ? 'Every month' : 'Every $every months',
};

String remindName(TaskRemind? remind) => switch (remind) {
  null => 'No reminder',
  TaskRemind.atTime => 'At the time',
  TaskRemind.tenMinutes => '10 min before',
  TaskRemind.oneHour => '1 hour before',
};

/// How [task] repeats, in words; null when it does not. A ticked time of a
/// repeating task is a copy that does not repeat itself, so it says how its
/// series in [all] repeats, as mockup 9's ticked "Water the plants · Daily".
String? repeatText(Task task, [Iterable<Task> all = const []]) {
  final series = all.where((other) => other.id == task.repeatOf).firstOrNull ?? task;
  return series.repeat == TaskRepeat.none ? null : repeatName(series.repeat, every: series.every);
}

/// The line under a task in the Planner (mockups 9 and 9b), such as
/// "18:00 · reminder set", "Yesterday · monthly", "Daily" or "Any time
/// today". A task done before today says when it was done, and a closed
/// payment says Paid or Skipped. [all] finds how a done copy repeats.
String taskLine(Task task, DateTime now, {Iterable<Task> all = const []}) {
  final today = taskDay(now);
  if (task.isPayment && task.isDone) {
    final closed = taskDay(task.doneAt!);
    return '${task.isSkipped ? 'Skipped' : 'Paid'} ${closed == today ? 'today' : pastDay(closed, now).toLowerCase()}';
  }
  if (task.isDone && task.due != today) return 'Done ${pastDay(taskDay(task.doneAt!), now).toLowerCase()}';
  final parts = [
    if (task.due.isBefore(today)) pastDay(task.due, now),
    if (task.minute case final minute?) taskTime(minute),
    if (task.minute != null && task.remind != null) 'reminder set',
    ?repeatText(task, all)?.toLowerCase(),
  ];
  if (parts.isEmpty) return task.due == today ? 'Any time today' : 'Any time';
  final line = parts.join(' · ');
  return line[0].toUpperCase() + line.substring(1);
}

/// The line under a task on Today's card (mockup 1): "Overdue · yesterday",
/// "Today · 18:00", "Daily" or "Today".
String todayLine(Task task, DateTime now, {Iterable<Task> all = const []}) {
  final today = taskDay(now);
  if (task.due.isBefore(today)) return 'Overdue · ${pastDay(task.due, now).toLowerCase()}';
  if (task.minute case final minute?) return 'Today · ${taskTime(minute)}';
  return repeatText(task, all) ?? 'Today';
}

/// The line under anything in Later (mockup 25b): "Mon 16 Nov · 20:00" or
/// "Tue 1 Dec · monthly".
String laterLine(Task task) => [
  weekdayDate(task.due),
  if (task.minute case final minute? when !task.isPayment) taskTime(minute),
  ?repeatText(task)?.toLowerCase(),
].join(' · ');

/// The line under a payment due by now in the Agenda (mockups 25 and 25c):
/// "Every 84 days", "Due yesterday" or "Due Wed 11 Nov".
String paymentLine(Task payment, DateTime now) {
  final today = taskDay(now);
  if (payment.due == today) return repeatText(payment) ?? 'Due today';
  return payment.due == DateTime(today.year, today.month, today.day - 1)
      ? 'Due yesterday'
      : 'Due ${weekdayDate(payment.due)}';
}

/// The same on Today's card (mockups 25f and 25g): "Due today", "Due
/// tomorrow" or "Not seen yet · 14 Nov".
String todayPaymentLine(Task payment, DateTime now) {
  final today = taskDay(now);
  if (payment.due == today) return 'Due today';
  return payment.due.isAfter(today) ? 'Due tomorrow' : 'Not seen yet · ${shortDate(payment.due)}';
}

/// A payment not seen for four days or more is orange. Before that it is
/// grey: weekends and bank holidays delay debits (owner, 26 Dec 2026).
bool isLongUnseen(Task payment, DateTime now) =>
    !payment.isDone && !payment.due.isAfter(DateTime(now.year, now.month, now.day - 4));

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// The group a later [day] is in (mockup 25b): "Next 7 days", "This month",
/// then the month, with its year from a year ahead.
String laterGroup(DateTime day, DateTime now) {
  if (!day.isAfter(DateTime(now.year, now.month, now.day + 7))) return 'Next 7 days';
  if (day.year == now.year && day.month == now.month) return 'This month';
  final name = _monthNames[day.month - 1];
  return day.isBefore(DateTime(now.year + 1, now.month)) ? name : '$name ${day.year}';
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
