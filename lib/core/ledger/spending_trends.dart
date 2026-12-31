import 'dart:math' as math;

import 'ledger_types.dart';

/// Spending trends (Phase 11, part 2; mockup `Trends.dc.html`, 5d and 5e):
/// the last six months, each category this month against the same days of
/// last month, and an average day of the week. Worked out when asked from
/// the same rows as the Money tab, so it counts what Money counts: expenses
/// net of their refunds, a refund always in its purchase's month (owner,
/// 18 Nov 2026), and never lending, money in or card bills. Never saved.
///
/// Spending is only compared over days Loopd was recording: a month before
/// the first expense ever saved is left out of the line, the average and
/// last month's comparison count only months recorded from their first day,
/// and the weekday averages start at that first expense. On the 1st nothing
/// is compared, as that day has only begun, and one month alone is no
/// average (owner's phone test, 1 Jan 2027).
class SpendingTrends {
  const SpendingTrends({
    required this.today,
    required this.months,
    required this.averagePaise,
    required this.lastMonthDay,
    required this.lastByNowPaise,
    required this.comparedFrom,
    required this.categories,
    required this.weekdayPaise,
    required this.weekdaysFrom,
    required this.topShops,
    required this.isEmpty,
  });

  /// Works the trends out from [entries], the spending rows dated from
  /// [windowStart] up to the end of [today], as `LedgerDao.spendingEntries`
  /// gives them. [firstDate] is the local day (YYYY-MM-DD) of the first live
  /// expense ever saved, or null when there is none.
  factory SpendingTrends.from(List<SpendingEntry> entries, {required DateTime today, required String? firstDate}) {
    final day = DateTime(today.year, today.month, today.day);
    final byDay = <String, int>{};
    for (final e in entries) {
      if (e.isRefund) continue;
      byDay[e.localDate] = (byDay[e.localDate] ?? 0) + e.countedPaise;
    }
    final todayKey = dateKey(day);
    // Sums the days from [from] to [to], both included.
    int sum(DateTime from, DateTime to) {
      final a = dateKey(from);
      final b = dateKey(to);
      var total = 0;
      byDay.forEach((key, paise) {
        if (key.compareTo(a) >= 0 && key.compareTo(b) <= 0 && key.compareTo(todayKey) <= 0) total += paise;
      });
      return total;
    }

    final first = firstDate == null ? null : DateTime.parse(firstDate);
    final firstMonth = first == null ? null : DateTime(first.year, first.month);

    final months = [
      for (var i = 5; i >= 0; i--)
        () {
          final month = DateTime(day.year, day.month - i);
          return MonthSpend(
            month: month,
            paise: sum(month, DateTime(month.year, month.month + 1, 0)),
            recorded: firstMonth != null && !month.isBefore(firstMonth),
            whole: first != null && !first.isAfter(month),
          );
        }(),
    ];
    final whole = months.take(5).where((m) => m.whole).toList();
    final averagePaise = whole.length < 2 ? null : _rupees(whole.fold(0, (total, m) => total + m.paise) / whole.length);

    // The same day of last month, or its last day when it is shorter.
    final lastMonth = DateTime(day.year, day.month - 1);
    final lastLength = DateTime(day.year, day.month, 0).day;
    final lastMonthDay = DateTime(lastMonth.year, lastMonth.month, math.min(day.day, lastLength));
    final lastWhole = first != null && !first.isAfter(lastMonth);
    final compared = lastWhole && day.day > 1;

    final thisMonth = DateTime(day.year, day.month);
    final nowByCategory = <String, int>{};
    final thenByCategory = <String, int>{};
    final lastFrom = dateKey(lastMonth);
    final lastTo = dateKey(lastMonthDay);
    final thisFrom = dateKey(thisMonth);
    for (final e in entries) {
      if (e.isRefund) continue;
      if (e.localDate.compareTo(thisFrom) >= 0 && e.localDate.compareTo(todayKey) <= 0) {
        nowByCategory[e.categoryId] = (nowByCategory[e.categoryId] ?? 0) + e.countedPaise;
      } else if (compared && e.localDate.compareTo(lastFrom) >= 0 && e.localDate.compareTo(lastTo) <= 0) {
        thenByCategory[e.categoryId] = (thenByCategory[e.categoryId] ?? 0) + e.countedPaise;
      }
    }
    final categories = [
      for (final id in {...nowByCategory.keys, ...thenByCategory.keys})
        if ((nowByCategory[id] ?? 0) != 0 || (thenByCategory[id] ?? 0) != 0)
          CategoryTrend(
            categoryId: id,
            nowPaise: nowByCategory[id] ?? 0,
            thenPaise: compared ? thenByCategory[id] ?? 0 : null,
          ),
    ]..sort(CategoryTrend._byNow);

    // The 8 weeks before today, or from the first expense when that is
    // later; each weekday is counted as many times as it came.
    final eightWeeks = DateTime(day.year, day.month, day.day - weekdayDays);
    final weekdaysFrom = first != null && first.isAfter(eightWeeks) ? first : eightWeeks;
    final totals = List.filled(7, 0);
    final counts = List.filled(7, 0);
    for (var d = weekdaysFrom; d.isBefore(day); d = DateTime(d.year, d.month, d.day + 1)) {
      counts[d.weekday - 1]++;
      totals[d.weekday - 1] += byDay[dateKey(d)] ?? 0;
    }
    final weekdayPaise = [for (var i = 0; i < 7; i++) counts[i] == 0 ? null : _rupees(totals[i] / counts[i])];

    return SpendingTrends(
      today: day,
      months: months,
      averagePaise: averagePaise,
      lastMonthDay: lastMonthDay,
      lastByNowPaise: compared ? sum(lastMonth, lastMonthDay) : null,
      // The 2nd of the first month whose month before was recorded from its
      // first day.
      comparedFrom: compared || first == null
          ? null
          : lastWhole
          ? DateTime(day.year, day.month, 2)
          : DateTime(first.year, first.month + (first.day == 1 ? 1 : 2), 2),
      categories: categories,
      weekdayPaise: weekdayPaise,
      weekdaysFrom: weekdaysFrom,
      topShops: SpendingReport([
        for (final e in entries)
          if (e.localDate.compareTo(thisFrom) >= 0 && e.localDate.compareTo(todayKey) <= 0) e,
      ]).byShop.take(3).toList(),
      isEmpty: first == null,
    );
  }

  /// An average in whole rupees, as paise.
  static int _rupees(double paise) => (paise / 100).round() * 100;

  /// How many days before today the weekday averages look back: 8 weeks.
  static const weekdayDays = 56;

  /// The first day the trends read: the first of the month five months
  /// before [today]'s.
  static DateTime windowStart(DateTime today) => DateTime(today.year, today.month - 5);

  /// YYYY-MM-DD, as the ledger keeps local days.
  static String dateKey(DateTime day) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${day.year}-${two(day.month)}-${two(day.day)}';
  }

  /// The local day the trends were worked out for.
  final DateTime today;

  /// The last six months, oldest first; the last is this month so far.
  final List<MonthSpend> months;

  /// An average month, in whole rupees: the months before this one that
  /// were recorded from their first day. Null with fewer than two.
  final int? averagePaise;

  /// The day of last month that today is compared with: the same day, or
  /// the month's last day when it is shorter (31 March against 28 February).
  final DateTime lastMonthDay;

  /// What was spent last month up to [lastMonthDay]; null when last month
  /// was not recorded from its first day, or today is the 1st, so there is
  /// nothing fair to compare with.
  final int? lastByNowPaise;

  /// When there is nothing to compare with yet, the first day that will be
  /// compared; otherwise null.
  final DateTime? comparedFrom;

  /// Each category spent in this month so far or by [lastMonthDay], the
  /// most spent this month first.
  final List<CategoryTrend> categories;

  /// An average day for each weekday in whole rupees, Monday first, from [weekdaysFrom] up
  /// to yesterday; null for a weekday that did not come in those days.
  final List<int?> weekdayPaise;

  /// The first day of the weekday averages: 8 weeks ago, or the first
  /// expense when that is later.
  final DateTime weekdaysFrom;

  /// The three shops paid most this month so far, the most first (round
  /// 51), as `SpendingReport.byShop` counts them.
  final List<ShopSpending> topShops;

  /// Nothing was ever spent.
  final bool isEmpty;

  /// This month so far.
  int get soFarPaise => months.last.paise;

  /// This month so far less last month by [lastMonthDay]; null when there
  /// is nothing to compare with.
  int? get changePaise => lastByNowPaise == null ? null : soFarPaise - lastByNowPaise!;

  /// Whether the weekday averages cover fewer than 8 weeks.
  bool get weekdaysShort => weekdaysFrom.isAfter(DateTime(today.year, today.month, today.day - weekdayDays));

  /// The weekday with the most spent on an average day (1 Monday to
  /// 7 Sunday), or null when nothing was.
  int? get biggestWeekday {
    int? best;
    for (var i = 0; i < 7; i++) {
      final paise = weekdayPaise[i] ?? 0;
      if (paise > 0 && (best == null || paise > weekdayPaise[best - 1]!)) best = i + 1;
    }
    return best;
  }

  /// The category that went up the most, and the one that went down the
  /// most; null when none did, or when there is nothing to compare with.
  CategoryTrend? get mostUp => _most((change) => change > 0);
  CategoryTrend? get mostDown => _most((change) => change < 0);

  CategoryTrend? _most(bool Function(int change) keep) {
    CategoryTrend? best;
    for (final k in categories) {
      final change = k.changePaise;
      if (change == null || !keep(change)) continue;
      if (best == null || change.abs() > best.changePaise!.abs()) best = k;
    }
    return best;
  }
}

/// One calendar month's spending.
class MonthSpend {
  const MonthSpend({required this.month, required this.paise, required this.recorded, this.whole = false});

  /// The month's first day.
  final DateTime month;
  final int paise;

  /// Whether Loopd had started recording by then: the month of the first
  /// expense, or later.
  final bool recorded;

  /// Whether it was recorded from its first day, so it counts in the
  /// average.
  final bool whole;
}

/// One category this month so far, against the same days of last month.
class CategoryTrend {
  const CategoryTrend({required this.categoryId, required this.nowPaise, required this.thenPaise});

  final String categoryId;
  final int nowPaise;

  /// Null when last month cannot be compared.
  final int? thenPaise;

  int? get changePaise => thenPaise == null ? null : nowPaise - thenPaise!;

  static int _byNow(CategoryTrend a, CategoryTrend b) {
    final now = b.nowPaise.compareTo(a.nowPaise);
    if (now != 0) return now;
    final then = (b.thenPaise ?? 0).compareTo(a.thenPaise ?? 0);
    return then != 0 ? then : a.categoryId.compareTo(b.categoryId);
  }
}
