import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/planner/repeat_questions.dart';
import '../../../core/travel/travel_types.dart';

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

/// The line under a task on Today's card (mockup 45): "Late, since yesterday",
/// "18:00", "Daily" or "Today".
String todayLine(Task task, DateTime now, {Iterable<Task> all = const []}) {
  final today = taskDay(now);
  if (task.due.isBefore(today)) {
    final day = pastDay(task.due, now);
    return 'Late, since ${day == 'Yesterday' ? 'yesterday' : day}';
  }
  if (task.minute case final minute?) return taskTime(minute);
  return repeatText(task, all) ?? 'Today';
}

/// The line under anything in Later (mockup 25b): "Mon 16 Nov · 20:00" or
/// "Tue 1 Dec · monthly".
String laterLine(Task task) => [
  weekdayDate(task.due),
  if (task.minute case final minute? when !task.isPayment) taskTime(minute),
  ?repeatText(task)?.toLowerCase(),
  if (task.isFromBank && task.paidFrom == null) _fromBank,
].join(' · ');

const _fromBank = 'from your bank';

/// [due], and that the bank told of it when its card is not known: "Due today
/// · from your bank".
String _dueText(Task payment, String due) => payment.isFromBank && payment.paidFrom == null ? '$due · $_fromBank' : due;

/// The line under a payment due by now in the Agenda (mockups 25 and 25c):
/// "Every 84 days", "Due yesterday" or "Due Wed 11 Nov".
String paymentLine(Task payment, DateTime now) {
  final today = taskDay(now);
  if (payment.due == today) return repeatText(payment) ?? _dueText(payment, 'Due today');
  return _dueText(
    payment,
    payment.due == DateTime(today.year, today.month, today.day - 1)
        ? 'Due yesterday'
        : 'Due ${weekdayDate(payment.due)}',
  );
}

/// The same on Today's card (mockup 45): "Due today", "Due
/// tomorrow" or "Not seen yet · 14 Nov". While Gmail is [checking] it may
/// still be found, so it is only "Due 14 Nov" (owner, 26 Dec 2026).
String todayPaymentLine(Task payment, DateTime now, {bool checking = false}) {
  if (payment.isDone) return 'Paid';
  final today = taskDay(now);
  if (payment.due == today) return _dueText(payment, 'Due today');
  if (payment.due.isAfter(today)) return _dueText(payment, 'Due tomorrow');
  if (payment.isFromBank) return _dueText(payment, 'Due ${shortDate(payment.due)}');
  return checking ? 'Due ${shortDate(payment.due)}' : 'Not seen yet · ${shortDate(payment.due)}';
}

/// "₹50 more than usual", when the bank will take another amount this time;
/// null otherwise.
String? overUsualText(Task payment) => switch (payment.overUsualPaise) {
  0 => null,
  final over => '${formatRupees(over.abs())} ${over > 0 ? 'more' : 'less'} than usual',
};

/// "Repeat Skytel every 84 days?" (mockup 27).
String repeatTitle(RepeatQuestion question) {
  final often = switch (question.repeat) {
    TaskRepeat.monthly => 'every month',
    TaskRepeat.yearly => 'every year',
    final repeat => repeatName(repeat, every: question.every).toLowerCase(),
  };
  return 'Repeat ${question.name} $often?';
}

/// "₹859 on 3 Oct and today", or "Usually about ₹225 · last 3 months" when
/// the amount changes (mockups 27 and 27b).
String repeatLine(RepeatQuestion question, DateTime now) {
  if (question.varies) {
    final last = question.repeat == TaskRepeat.monthly ? 'last 3 months' : 'last 3 payments';
    return 'Usually about ${formatRupees(question.amountPaise)} · $last';
  }
  final days = [for (final day in question.days) day == taskDay(now) ? 'today' : shortDate(day)];
  return '${formatRupees(question.amountPaise)} on '
      '${days.sublist(0, days.length - 1).join(', ')} and ${days.last}';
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
/// from today until it is booked. Past Book by days are Tickets' to show.
bool showsBookBy(Trip trip, DateTime now) {
  final bookBy = trip.bookBy;
  final today = taskDay(now);
  return trip.planned && bookBy != null && !taskDay(bookBy).isBefore(today) && !taskDay(trip.date).isBefore(today);
}

/// "Book CBE ticket", as the mockup's "Book Coimbatore ticket".
String bookByTitle(Trip trip) => 'Book ${trip.to.isEmpty ? trip.ticketName : trip.to} ticket';
