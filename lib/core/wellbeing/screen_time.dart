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
  const UsageDay({required this.day, required this.hours, required this.unlocks, required this.apps});

  /// Local midnight.
  final DateTime day;

  /// Time on screen in each of the 24 hours.
  final List<Duration> hours;
  final int unlocks;
  final List<AppUse> apps;

  Duration get total => hours.fold(Duration.zero, (a, b) => a + b);
}

/// Screen time for the last 14 days, as Android still keeps it (proposal
/// section 9, mockup 11 and W3, W4). Worked out when read, never saved:
/// daily summaries come in Phase 9, part 2.
class ScreenTime {
  ScreenTime({required this.days, required this.firstDay, required this.now})
    : assert(days.length >= 7, 'the screen shows seven days');

  factory ScreenTime.fromReport(UsageReport report, DateTime now) {
    final first = report.firstEventAt;
    final firstAt = first == null ? null : DateTime.fromMillisecondsSinceEpoch(first);
    return ScreenTime(
      now: now,
      firstDay: firstAt == null ? null : DateTime(firstAt.year, firstAt.month, firstAt.day),
      days: [
        for (final d in report.days)
          UsageDay(
            day: _midnight(DateTime.fromMillisecondsSinceEpoch(d.dayStart)),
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
          ),
      ],
    );
  }

  /// Oldest first; the last is today.
  final List<UsageDay> days;

  /// The first day Android still has figures for; null when it has none.
  final DateTime? firstDay;
  final DateTime now;

  /// How many days the comparison with last week needs.
  static const comparisonDays = 14;

  /// An app shows in a list once it was on screen this long.
  static const listedFrom = Duration(minutes: 1);

  UsageDay get today => days.last;

  /// The chart's seven days, today last.
  List<UsageDay> get lastSeven => days.sublist(days.length - 7);

  /// Whether Android still had figures for [day] (dashed in W3 when not).
  bool isKnown(UsageDay day) => firstDay != null && !day.day.isBefore(firstDay!);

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
  /// of day, in whole percent (negative is less). Null until Android has
  /// figures for all 14 days, or when the week before had none.
  int? get changeOnLastWeek {
    if (days.length < comparisonDays) return null;
    final span = days.sublist(days.length - comparisonDays);
    if (!isKnown(span.first)) return null;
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
  List<AppUse> get appsToday => _ranked(today.apps);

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
