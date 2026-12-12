import '../platform/platform_api.g.dart';

/// One app's use over a day or a week.
class AppUse {
  const AppUse({required this.packageName, required this.time, required this.opens});

  final String packageName;
  final Duration time;
  final int opens;
}

/// One day of screen time, from local midnight.
class UsageDay {
  const UsageDay({
    required this.day,
    required this.hours,
    required this.unlocks,
    required this.apps,
    this.known = true,
  });

  /// Local midnight.
  final DateTime day;

  /// Time on screen in each of the 24 hours.
  final List<Duration> hours;
  final int unlocks;
  final List<AppUse> apps;

  /// Whether there are figures for it: Android still keeps them, or the day
  /// was saved (dashed in W3 when not).
  final bool known;

  Duration get total => hours.fold(Duration.zero, (a, b) => a + b);
}

/// The days in [report], oldest first, as Android counted them. Days before
/// Android's first event have no figures.
List<UsageDay> usageDaysOf(UsageReport report) {
  final first = report.firstEventAt;
  final firstAt = first == null ? null : DateTime.fromMillisecondsSinceEpoch(first);
  final firstDay = firstAt == null ? null : DateTime(firstAt.year, firstAt.month, firstAt.day);
  return [for (final d in report.days) _usageDay(DateTime.fromMillisecondsSinceEpoch(d.dayStart), d, firstDay)];
}

UsageDay _usageDay(DateTime start, UsageDayReport d, DateTime? firstDay) {
  final day = DateTime(start.year, start.month, start.day);
  return UsageDay(
    day: day,
    hours: [for (final ms in d.hourMillis) Duration(milliseconds: ms)],
    unlocks: d.unlocks,
    apps: [
      for (final a in d.apps)
        AppUse(
          packageName: a.packageName,
          time: Duration(milliseconds: a.millis),
          opens: a.opens,
        ),
    ],
    known: firstDay != null && !day.isBefore(firstDay),
  );
}

/// Screen time for the last 14 days (proposal section 9, mockup 11 and W3,
/// W4): what Android still keeps, with the finished days Loopd saved in
/// their place (Phase 9, part 2), so a day lasts longer than Android keeps
/// it.
class ScreenTime {
  ScreenTime({required this.days, required this.now}) : assert(days.length >= 7, 'the screen shows seven days');

  /// [report]'s days, each finished day in [saved] taking the place of
  /// Android's. Today is always Android's.
  factory ScreenTime.fromReport(UsageReport report, DateTime now, {Iterable<UsageDay> saved = const []}) {
    final kept = {for (final d in saved) d.day: d};
    final read = usageDaysOf(report);
    return ScreenTime(
      now: now,
      days: [
        for (final (i, d) in read.indexed)
          if (i < read.length - 1 && kept[d.day] != null) kept[d.day]! else d,
      ],
    );
  }

  /// Oldest first; the last is today.
  final List<UsageDay> days;

  final DateTime now;

  /// The first of [days] with figures; null when none has.
  DateTime? get firstDay {
    for (final d in days) {
      if (d.known) return d.day;
    }
    return null;
  }

  /// How many days the comparison with last week needs.
  static const comparisonDays = 14;

  /// An app shows in a list once it was on screen this long.
  static const listedFrom = Duration(minutes: 1);

  UsageDay get today => days.last;

  /// The chart's seven days, today last.
  List<UsageDay> get lastSeven => days.sublist(days.length - 7);

  /// Whether there are figures for [day] (dashed in W3 when not).
  bool isKnown(UsageDay day) => day.known;

  List<UsageDay> get _knownSeven => [
    for (final d in lastSeven)
      if (isKnown(d)) d,
  ];

  /// How many of the chart's seven days have figures.
  int get knownDays => _knownSeven.length;

  /// The average of the chart's days with figures, today included.
  Duration? get dailyAverage {
    final known = _knownSeven;
    if (known.isEmpty) return null;
    final total = known.fold(Duration.zero, (sum, d) => sum + d.total);
    return Duration(milliseconds: (total.inMilliseconds / known.length).round());
  }

  /// The chart's busiest day; null when nothing was used.
  UsageDay? get heaviest {
    UsageDay? best;
    for (final d in _knownSeven) {
      if (d.total > Duration.zero && (best == null || d.total > best.total)) best = d;
    }
    return best;
  }

  /// The last seven days against the seven before them, cut at the same time
  /// of day, in whole percent (negative is less). Null until all 14 days
  /// have figures, or when the week before had none.
  int? get changeOnLastWeek {
    if (days.length < comparisonDays) return null;
    final span = days.sublist(days.length - comparisonDays);
    if (!span.every(isKnown)) return null;
    final thisWeek = span.sublist(7).fold(Duration.zero, (sum, d) => sum + d.total);
    // The same weekday last week counts only up to this time of day.
    final sameDay = span[6];
    var lastWeek = span.sublist(0, 6).fold(Duration.zero, (sum, d) => sum + d.total);
    for (var hour = 0; hour < now.hour; hour++) {
      lastWeek += sameDay.hours[hour];
    }
    lastWeek += sameDay.hours[now.hour] * (now.minute / 60);
    if (lastWeek <= Duration.zero) return null;
    return ((thisWeek - lastWeek).inMilliseconds / lastWeek.inMilliseconds * 100).round();
  }

  /// Today's apps, most used first.
  List<AppUse> get appsToday => appsOn(today);

  /// [day]'s apps, most used first (W5: a day picked).
  List<AppUse> appsOn(UsageDay day) => _ranked(day.apps);

  /// Monday of this week, or the first day with figures when that is later
  /// (W4: "Mon 7 Dec to today").
  DateTime get weekStart {
    final monday = _midnight(today.day.subtract(Duration(days: today.day.weekday - DateTime.monday)));
    final first = firstDay;
    return first != null && first.isAfter(monday) ? first : monday;
  }

  /// This week's apps, Monday to today, most used first.
  List<AppUse> get appsThisWeek {
    final start = weekStart;
    final time = <String, Duration>{};
    final opens = <String, int>{};
    for (final d in days) {
      if (d.day.isBefore(start)) continue;
      for (final a in d.apps) {
        time.update(a.packageName, (t) => t + a.time, ifAbsent: () => a.time);
        opens.update(a.packageName, (n) => n + a.opens, ifAbsent: () => a.opens);
      }
    }
    return _ranked([for (final app in time.keys) AppUse(packageName: app, time: time[app]!, opens: opens[app]!)]);
  }

  static List<AppUse> _ranked(List<AppUse> apps) =>
      [
        for (final a in apps)
          if (a.time >= listedFrom) a,
      ]..sort((a, b) {
        final byTime = b.time.compareTo(a.time);
        return byTime != 0 ? byTime : a.packageName.compareTo(b.packageName);
      });

  static DateTime _midnight(DateTime t) => DateTime(t.year, t.month, t.day);
}

/// "3 h 12 m", "58 m" or "0 m" (mockup 11).
String screenTimeText(Duration time) {
  final minutes = time.inMinutes;
  final hours = minutes ~/ 60;
  return hours == 0 ? '$minutes m' : '$hours h ${minutes % 60} m';
}

/// A bar's label: "3h12" or "58m" (mockup 11).
String screenTimeBarLabel(Duration time) {
  final minutes = time.inMinutes;
  final hours = minutes ~/ 60;
  return hours == 0 ? '${minutes}m' : '${hours}h${(minutes % 60).toString().padLeft(2, '0')}';
}
