/// Reads the date and time a bank wrote in a message. Banks write dates
/// differently (13-11-2026, 05/11/26, 13Nov26, 03-Nov-26, 2026-11-11), so
/// every form is tried (proposal section 5, step 4).
///
/// Returns null when the message has no date that makes sense next to
/// [receivedAt]: then the time the message arrived is used.
DateTime? readMessageTime(String text, DateTime receivedAt) {
  final date = _readDate(text);
  if (date == null) return null;
  var (day, end) = date;
  if (day.year == 1) {
    // No year written: the latest one that is not in the future.
    day = DateTime(receivedAt.year, day.month, day.day);
    if (day.isAfter(receivedAt.add(const Duration(days: 1)))) day = DateTime(receivedAt.year - 1, day.month, day.day);
  }
  final time = _readTime(text, end);
  final DateTime at;
  if (time != null) {
    at = DateTime(day.year, day.month, day.day, time.$1, time.$2, time.$3);
  } else if (_sameDay(day, receivedAt)) {
    at = receivedAt;
  } else {
    // A day with no time: midday, so it stays on that day in every view.
    at = DateTime(day.year, day.month, day.day, 12);
  }
  // A message can arrive late, but not before it happened, and not about
  // something more than a year old.
  if (at.isAfter(receivedAt.add(const Duration(days: 1)))) return null;
  if (at.isBefore(receivedAt.subtract(const Duration(days: 400)))) return null;
  return at;
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

const _months = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

// 2026-11-11, as HDFC writes it before the time ("2026-11-11:20:15:30").
final _isoDate = RegExp(r'\b(20\d{2})-(\d{1,2})-(\d{1,2})\b');
// 13-11-2026, 13/11/26, 13.11.2026
final _numericDate = RegExp(r'\b(\d{1,2})[-/.](\d{1,2})[-/.](\d{4}|\d{2})\b');
// 13Nov26, 03-Nov-26, 3 Nov 2026, 05-NOV-2026, and HDFC's emails: 28 Nov, 2026
final _namedDate = RegExp(
  r'\b(\d{1,2})[- ]?(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*(?:[- ]|, ?)?(\d{4}|\d{2})?\b',
  caseSensitive: false,
);
// ICICI's emails: Dec 01, 2026
final _monthFirstDate = RegExp(
  r'\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]* (\d{1,2}),? (\d{4})\b',
  caseSensitive: false,
);
// 10:39:21 am, 20:15, and ICICI's emails: 09:13 p.m.
final _time = RegExp(r'(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(am|pm|a\.m\.|p\.m\.|hrs)?', caseSensitive: false);

/// The first date in [text] and where it ends.
(DateTime, int)? _readDate(String text) {
  final found = <(int, DateTime, int)>[];
  void add(RegExpMatch m, int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return;
    final at = DateTime(year, month, day);
    if (at.month != month) return; // 31 Nov and the like
    found.add((m.start, at, m.end));
  }

  for (final m in _isoDate.allMatches(text)) {
    add(m, int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }
  for (final m in _numericDate.allMatches(text)) {
    final y = m[3]!;
    add(m, y.length == 2 ? 2000 + int.parse(y) : int.parse(y), int.parse(m[2]!), int.parse(m[1]!));
  }
  for (final m in _namedDate.allMatches(text)) {
    final y = m[3];
    final month = _months[m[2]!.toLowerCase()]!;
    // A year left out ("03-Nov") is filled in later from when it arrived.
    final year = y == null ? 0 : (y.length == 2 ? 2000 + int.parse(y) : int.parse(y));
    add(m, year == 0 ? 1 : year, month, int.parse(m[1]!));
  }
  for (final m in _monthFirstDate.allMatches(text)) {
    add(m, int.parse(m[3]!), _months[m[1]!.toLowerCase()]!, int.parse(m[2]!));
  }
  if (found.isEmpty) return null;
  found.sort((a, b) => a.$1.compareTo(b.$1));
  final first = found.first;
  return (first.$2, first.$3);
}

/// The first time of day at or after [from], or anywhere when there is none
/// after the date.
(int, int, int)? _readTime(String text, int from) {
  // Searched from the end of the date, so "2026-11-04:20:15:30" reads
  // 20:15:30 and not the 04 of the date.
  final after = _time.allMatches(text, from);
  final m = after.isNotEmpty ? after.first : _time.firstMatch(text);
  if (m == null) return null;
  var hour = int.parse(m[1]!);
  final minute = int.parse(m[2]!);
  final second = m[3] == null ? 0 : int.parse(m[3]!);
  final half = m[4]?.toLowerCase().replaceAll('.', '');
  if (half == 'pm' && hour < 12) hour += 12;
  if (half == 'am' && hour == 12) hour = 0;
  if (hour > 23 || minute > 59 || second > 59) return null;
  return (hour, minute, second);
}
