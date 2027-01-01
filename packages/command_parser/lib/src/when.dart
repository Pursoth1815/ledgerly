/// Days and times in a typed line: "tomorrow", "next monday", "5 Dec",
/// "6pm", "18:30". Each function looks at the words from one place and says
/// how many it used, or null.
library;

const _months = {
  'jan': 1, 'january': 1, 'feb': 2, 'february': 2, 'mar': 3, 'march': 3, 'apr': 4, 'april': 4, 'may': 5, //
  'jun': 6, 'june': 6, 'jul': 7, 'july': 7, 'aug': 8, 'august': 8, 'sep': 9, 'sept': 9, 'september': 9,
  'oct': 10, 'october': 10, 'nov': 11, 'november': 11, 'dec': 12, 'december': 12,
};

const _weekdays = {
  'mon': 1, 'monday': 1, 'tue': 2, 'tues': 2, 'tuesday': 2, 'wed': 3, 'wednesday': 3, 'thu': 4, 'thur': 4, //
  'thurs': 4, 'thursday': 4, 'fri': 5, 'friday': 5, 'sat': 6, 'saturday': 6, 'sun': 7, 'sunday': 7,
};

/// Today, tomorrow and the day after in Tamil with English letters, spelt many
/// ways: "innaiku", "naalaiku" or "nalaikku", "naalanniku".
final _tamilDays = [
  RegExp(r'^in+(?:ai|a|i)k+[iu]$'),
  RegExp(r'^na+l(?:ai|(?:ai|a|e|i)k+[iu]|a*ik)$'),
  RegExp(r'^na+l+a+n+(?:ai|a|i)k+[iu]$'),
];

/// The month [word] names, 1 to 12, or null: "oct", "october".
int? monthNumber(String word) => _months[word];

/// A day found at [at] in [words] (lower case): the day at midnight and how
/// many words it used. A date without a year is the next one, today
/// included; a weekday is the next one after today.
({DateTime day, int used})? dayAt(List<String> words, int at, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  DateTime plus(int days) => DateTime(today.year, today.month, today.day + days);
  String word(int i) => i < words.length ? words[i] : '';

  switch (word(at)) {
    case 'today' || 'tonight':
      return (day: today, used: 1);
    case 'tomorrow' || 'tmrw' || 'tmr' || 'tomo':
      return (day: plus(1), used: 1);
    case 'day' when word(at + 1) == 'after' && word(at + 2) == 'tomorrow':
      return (day: plus(2), used: 3);
    case 'in' when word(at + 2) == 'days' || word(at + 2) == 'day':
      final count = word(at + 1) == 'a' ? 1 : int.tryParse(word(at + 1));
      if (count != null && count > 0 && count < 367) return (day: plus(count), used: 3);
    case 'in' when word(at + 1) == 'a' && word(at + 2) == 'week':
      return (day: plus(7), used: 3);
    case 'next' || 'this' when _weekdays.containsKey(word(at + 1)):
      return (day: _nextWeekday(today, _weekdays[word(at + 1)]!), used: 2);
  }
  for (final (days, said) in _tamilDays.indexed) {
    if (said.hasMatch(word(at))) return (day: plus(days), used: 1);
  }
  if (_weekdays[word(at)] case final weekday?) return (day: _nextWeekday(today, weekday), used: 1);

  // "5 dec", "5th december", "dec 5", "december 5th".
  final dayFirst = _dayNumber(word(at));
  final monthAfter = _months[word(at + 1)];
  if (dayFirst != null && monthAfter != null) {
    final day = _date(today, monthAfter, dayFirst);
    return day == null ? null : (day: day, used: 2);
  }
  if (_months[word(at)] case final month?) {
    final number = _dayNumber(word(at + 1));
    if (number != null) {
      final day = _date(today, month, number);
      return day == null ? null : (day: day, used: 2);
    }
  }
  // "on 22nd": the next one.
  if (_onlyDay(words, at) case final number?) {
    for (var month = today.month; month < today.month + 12; month++) {
      final date = DateTime(today.year, month, number);
      if (date.day == number && !date.isBefore(today)) return (day: date, used: 1);
    }
  }
  // "5/12" or "5-12", day then month.
  if (RegExp(r'^(\d{1,2})[/-](\d{1,2})$').firstMatch(word(at)) case final match?) {
    final day = _date(today, int.parse(match.group(2)!), int.parse(match.group(1)!));
    if (day != null) return (day: day, used: 1);
  }
  return null;
}

/// The day an expense was paid, found at [at] in [words] (lower case): the
/// day at midnight and how many words it used. It is never after today:
/// "yesterday", "2 days ago", "monday" (the last one, today included),
/// "24th november", "24 nov 2026", "nov 24", "24/11", "24-11-26" or
/// "24/11/2026". A date without a year is the last one, today included;
/// one with a year still to come is not a day an expense was paid.
({DateTime day, int used})? pastDayAt(List<String> words, int at, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  DateTime minus(int days) => DateTime(today.year, today.month, today.day - days);
  String word(int i) => i < words.length ? words[i] : '';
  ({DateTime day, int used})? past(DateTime? day, int used) =>
      day == null || day.isAfter(today) ? null : (day: day, used: used);

  switch (word(at)) {
    case 'today':
      return (day: today, used: 1);
    case 'yesterday' || 'yday':
      return (day: minus(1), used: 1);
    case 'day' when word(at + 1) == 'before' && word(at + 2) == 'yesterday':
      return (day: minus(2), used: 3);
    case 'last' when _weekdays.containsKey(word(at + 1)):
      return (day: _lastWeekday(today, _weekdays[word(at + 1)]!), used: 2);
  }
  if (word(at + 2) == 'ago' && (word(at + 1) == 'days' || word(at + 1) == 'day')) {
    final count = word(at) == 'a' ? 1 : int.tryParse(word(at));
    if (count != null && count > 0 && count < 367) return (day: minus(count), used: 3);
  }
  if (_weekdays[word(at)] case final weekday?) return (day: _lastWeekday(today, weekday), used: 1);

  // "24 nov", "24th november", "nov 24", each with an optional year.
  int? yearAt(int i) {
    final year = int.tryParse(word(i));
    return year != null && year >= 2000 && year < 2100 ? year : null;
  }

  final dayFirst = _dayNumber(word(at));
  final monthAfter = _months[word(at + 1)];
  if (dayFirst != null && monthAfter != null) {
    final year = yearAt(at + 2);
    return past(_pastDate(today, monthAfter, dayFirst, year), year == null ? 2 : 3);
  }
  if (_months[word(at)] case final month?) {
    if (_dayNumber(word(at + 1)) case final number?) {
      final year = yearAt(at + 2);
      return past(_pastDate(today, month, number, year), year == null ? 2 : 3);
    }
  }
  // "on 22nd": the last one, today included.
  if (_onlyDay(words, at) case final number?) {
    for (var month = today.month; month > today.month - 12; month--) {
      final date = DateTime(today.year, month, number);
      if (date.day == number && !date.isAfter(today)) return (day: date, used: 1);
    }
  }
  // "24/11", "24-11", "24/11/26", "24/11/2026": day, then month.
  if (RegExp(r'^(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2}|\d{4}))?$').firstMatch(word(at)) case final match?) {
    final year = switch (match.group(3)) {
      final text? when text.length == 2 => 2000 + int.parse(text),
      final text? => int.parse(text),
      null => null,
    };
    return past(_pastDate(today, int.parse(match.group(2)!), int.parse(match.group(1)!), year), 1);
  }
  return null;
}

/// A time found at [at]: minutes after midnight and how many words it used.
/// "6pm", "6 pm", "6:30pm", "6.30 pm", "18:00" and "noon". A bare "6" is not
/// a time.
({int minute, int used})? timeAt(List<String> words, int at) {
  String word(int i) => i < words.length ? words[i] : '';
  final first = word(at);
  if (first == 'noon') return (minute: 12 * 60, used: 1);
  if (first == 'midnight') return (minute: 0, used: 1);

  final joined = RegExp(r'^(\d{1,2})(?:[:.](\d{2}))?(am|pm)$').firstMatch(first);
  if (joined != null) return _twelveHour(joined.group(1)!, joined.group(2), joined.group(3)!, 1);
  final bare = RegExp(r'^(\d{1,2})(?:[:.](\d{2}))?$').firstMatch(first);
  if (bare != null && (word(at + 1) == 'am' || word(at + 1) == 'pm')) {
    return _twelveHour(bare.group(1)!, bare.group(2), word(at + 1), 2);
  }
  final clock = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(first);
  if (clock != null) {
    final hour = int.parse(clock.group(1)!);
    final minute = int.parse(clock.group(2)!);
    if (hour < 24 && minute < 60) return (minute: hour * 60 + minute, used: 1);
  }
  return null;
}

({int minute, int used})? _twelveHour(String hourText, String? minuteText, String half, int used) {
  final hour = int.parse(hourText);
  final minute = int.parse(minuteText ?? '0');
  if (hour < 1 || hour > 12 || minute > 59) return null;
  final hour24 = hour % 12 + (half == 'pm' ? 12 : 0);
  return (minute: hour24 * 60 + minute, used: used);
}

/// The day in "on 22nd", with no month said.
int? _onlyDay(List<String> words, int at) =>
    at > 0 && words[at - 1] == 'on' && RegExp(r'^\d{1,2}(st|nd|rd|th)$').hasMatch(words[at])
    ? _dayNumber(words[at])
    : null;

int? _dayNumber(String word) {
  final match = RegExp(r'^(\d{1,2})(st|nd|rd|th)?$').firstMatch(word);
  if (match == null) return null;
  final day = int.parse(match.group(1)!);
  return day >= 1 && day <= 31 ? day : null;
}

/// The next [month] and [day], today included; null for a day the month
/// does not have.
DateTime? _date(DateTime today, int month, int day) {
  if (month < 1 || month > 12) return null;
  for (final year in [today.year, today.year + 1]) {
    final date = DateTime(year, month, day);
    if (date.month != month) return null;
    if (!date.isBefore(today)) return date;
  }
  return null;
}

/// [month] and [day] in [year], or the last one not after today; null
/// for a day the month does not have.
DateTime? _pastDate(DateTime today, int month, int day, int? year) {
  if (month < 1 || month > 12) return null;
  for (final y in year == null ? [today.year, today.year - 1] : [year]) {
    final date = DateTime(y, month, day);
    if (date.month != month) return null;
    if (year != null || !date.isAfter(today)) return date;
  }
  return null;
}

/// The last [weekday], today included.
DateTime _lastWeekday(DateTime today, int weekday) =>
    DateTime(today.year, today.month, today.day - (today.weekday - weekday + 7) % 7);

DateTime _nextWeekday(DateTime today, int weekday) {
  final ahead = (weekday - today.weekday + 7) % 7;
  return DateTime(today.year, today.month, today.day + (ahead == 0 ? 7 : ahead));
}
