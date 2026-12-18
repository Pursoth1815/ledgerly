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
  // "5/12" or "5-12", day then month.
  if (RegExp(r'^(\d{1,2})[/-](\d{1,2})$').firstMatch(word(at)) case final match?) {
    final day = _date(today, int.parse(match.group(2)!), int.parse(match.group(1)!));
    if (day != null) return (day: day, used: 1);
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

DateTime _nextWeekday(DateTime today, int weekday) {
  final ahead = (weekday - today.weekday + 7) % 7;
  return DateTime(today.year, today.month, today.day + (ahead == 0 ? 7 : ahead));
}
