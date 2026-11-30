const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// "Sunday, 15 November", read out for the week on Today. English only for
/// now.
String todayDateLabel(DateTime date) => '${_days[date.weekday - 1]}, ${date.day} ${monthName(date)}';

/// "Sun".
String shortWeekday(DateTime date) => _days[date.weekday - 1].substring(0, 3);

/// The seven days of [date]'s week, Monday first, as Money counts weeks.
/// Counted in calendar days, so a clock change never repeats or skips one.
List<DateTime> weekOf(DateTime date) => [
  for (var i = 1; i <= 7; i++) DateTime(date.year, date.month, date.day - date.weekday + i),
];

/// "November".
String monthName(DateTime date) => _months[date.month - 1];

/// The local day as YYYY-MM-DD, as the ledger stores it.
String localDay(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
