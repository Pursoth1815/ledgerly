import '../ledger/ledger_defaults.dart';
import '../ledger/ledger_types.dart';
import 'payment_matches.dart';
import 'planner_types.dart';

/// "Repeat Skytel every 84 days?" (Phase 12, part 1, PR C, mockups 27 and
/// 27b). Pure rules: nothing here is saved.
class RepeatQuestion {
  const RepeatQuestion({
    required this.shopKey,
    required this.name,
    required this.categoryId,
    required this.repeat,
    required this.every,
    required this.paid,
    required this.days,
    required this.next,
  });

  final String shopKey;

  /// The shop and category of the last payment.
  final String name;
  final String categoryId;
  final TaskRepeat repeat;
  final int every;

  /// What was paid, oldest first, and on which days.
  final List<int> paid;
  final List<DateTime> days;

  /// When it is due next.
  final DateTime next;

  bool get varies => paid.toSet().length > 1;
  int get amountPaise => varies ? usualPaise(paid) : paid.last;
}

/// At most this many are answered in a day (owner, 26 Dec 2026).
const repeatQuestionsADay = 3;

/// The only categories where two payments, or changing amounts, are enough.
const _regularCategoryIds = {
  billsCategoryId,
  'category-rent',
  'category-subscriptions',
  insuranceCategoryId,
  investmentsCategoryId,
};

/// Recharges sold for so many days, which are not a number of months.
const _planDays = {70, 77, 84, 90, 180};

/// A year and some days late.
const _longestGap = 370;

/// How far back [repeatQuestions] needs the spending.
const repeatHistory = Duration(days: 2 * _longestGap + 10);

/// The shops to ask about on [today], the last paid first. Not one in the
/// Agenda, nor one in [never], nor where the owner buys other things too.
List<RepeatQuestion> repeatQuestions(
  List<SpendingEntry> spending,
  List<Task> tasks, {
  required Iterable<String> never,
  required DateTime today,
}) {
  // A repeating payment leaves these, stopped or deleted since too.
  final linked = {
    for (final task in tasks)
      if (task.repeatOf != null || !task.isDone) ?task.expenseId,
  };
  final open = [
    for (final task in tasks)
      if (task.isPayment && !task.isDone) task,
  ];
  bool skipped(String shop) =>
      never.any((key) => key == shop || sameShop(key, shop)) ||
      open.any((payment) => payment.shopKey == shop || sameShop(payment.title, shop));

  final shops = <String, List<SpendingEntry>>{};
  for (final entry in [...spending]..sort((a, b) => a.occurredAt.compareTo(b.occurredAt))) {
    final key = entry.shopKey;
    if (key != null && entry.countedPaise > 0) (shops[key] ??= []).add(entry);
  }
  return [
    for (final MapEntry(key: shop, value: entries) in shops.entries)
      if (entries.length > 1 && !entries.any((entry) => linked.contains(entry.id)) && !skipped(shop))
        ?_question(shop, entries, taskDay(today)),
  ]..sort((a, b) => b.days.last.compareTo(a.days.last));
}

DateTime _day(SpendingEntry entry) => taskDay(entry.occurredAt.toLocal());

/// 1 for about a month between two payments, 2 for about two; 0 otherwise.
int _months(int days) => switch (days) {
  >= 26 && <= 35 => 1,
  >= 56 && <= 66 => 2,
  _ => 0,
};

RepeatQuestion? _question(String shop, List<SpendingEntry> entries, DateTime today) {
  int gap(int i) => daysBetween(_day(entries[i - 1]), _day(entries[i]));
  final last = entries.length - 1;
  final regular = _regularCategoryIds.contains(entries[last].categoryId);
  // Where the regular payments start, and how many of them are the reason.
  int? start;
  var count = 3;
  if (last >= 2) {
    final months = _months(gap(last));
    final same = {for (var i = last - 2; i <= last; i++) entries[i].billPaise}.length == 1;
    if (months > 0 && _months(gap(last - 1)) == months && (regular || (same && months == 1))) {
      start = last - 2;
      while (start! > 0 && _months(gap(start)) == months) {
        start--;
      }
    }
  }
  if (start == null &&
      regular &&
      gap(last) >= 60 &&
      gap(last) <= _longestGap &&
      entries[last].billPaise == entries[last - 1].billPaise) {
    start = last - 1;
    count = 2;
  }
  if (start == null) return null;
  // Another purchase there lately: the owner buys other things too.
  if (start > 0 && daysBetween(_day(entries[start - 1]), _day(entries[last])) <= otherPurchases.inDays) return null;

  final reason = entries.sublist(last + 1 - count);
  final days = [for (final entry in reason) _day(entry)];
  final (repeat, every) = _repeatOf(days);
  final next = nextTaskDate(repeat, days.last, days.last, every: every);
  // Long past: it has probably ended.
  if (daysBetween(next, today) > 7) return null;
  return RepeatQuestion(
    shopKey: shop,
    name: entries[last].merchant!.trim(),
    categoryId: entries[last].categoryId,
    repeat: repeat,
    every: every,
    paid: [for (final entry in reason) entry.billPaise],
    days: days,
    next: next,
  );
}

/// How payments on [days] repeat: every so many months when they keep about
/// the same date, and every so many days for a recharge or anything else.
(TaskRepeat, int) _repeatOf(List<DateTime> days) {
  final before = days[days.length - 2];
  final gap = daysBetween(before, days.last);
  if (days.length > 2) {
    // A recharge of 28 days comes a little earlier each month.
    if (gap % 28 == 0 && daysBetween(days[days.length - 3], before) == gap) return (TaskRepeat.days, gap);
    return _months(gap) == 1 ? (TaskRepeat.monthly, 1) : (TaskRepeat.months, 2);
  }
  final months = (gap / 30.44).round();
  // How far the last one is from the same date, so many months on.
  final off = daysBetween(nextTaskDate(TaskRepeat.months, before, before, every: months), days.last).abs();
  if (off > 3 || (off > 0 && _planDays.contains(gap))) return (TaskRepeat.days, gap);
  return months == 12 ? (TaskRepeat.yearly, 1) : (TaskRepeat.months, months);
}
