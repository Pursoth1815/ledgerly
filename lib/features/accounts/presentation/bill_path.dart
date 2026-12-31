import 'dart:math' as math;

import '../../../core/card_bills/card_bills.dart';

/// How a card's running bill grows (mockup `BillingDate.dc.html`, owner,
/// 31 Dec 2026): what it had come to at the end of each day so far, when it
/// closes, and what it reaches if the rest of it goes the same way.
class BillPath {
  const BillPath({
    required this.days,
    required this.closesIn,
    required this.growth,
    required this.pacePaise,
    required this.lastPaise,
  });

  factory BillPath.of(CardBill bill, DateTime now) {
    int number(DateTime date) => DateTime.utc(date.year, date.month, date.day).difference(_epoch).inDays;
    final from = number(bill.from);
    final days = number(bill.due) - from;
    final today = (number(now) - from + 1).clamp(1, days);
    final perDay = List.filled(today, 0);
    for (final entry in bill.entries) {
      final day = (number(DateTime.parse(entry.localDate)) - from).clamp(0, today - 1);
      perDay[day] += entry.isRefund ? -entry.amountPaise : entry.billPaise;
    }
    var sum = 0;
    final growth = [for (final paise in perDay) math.max(0, sum += paise)];
    // The end is the bill's own total, so the line and the card always agree.
    growth.last = bill.totalPaise;
    return BillPath(
      days: days,
      closesIn: number(bill.due) - number(now),
      growth: growth,
      pacePaise: _pace(bill.totalPaise, today, days),
      lastPaise: bill.lastTotalPaise > 0 ? bill.lastTotalPaise : null,
    );
  }

  static final _epoch = DateTime.utc(2000);

  /// Fewer days than this say nothing about the rest of the month.
  static const minPaceDays = 3;

  /// To the nearest ₹100, as it is only a guess, and never less than what is
  /// already spent.
  static int? _pace(int totalPaise, int today, int days) {
    if (today < minPaceDays || totalPaise <= 0) return null;
    const step = 100 * 100;
    return math.max(totalPaise, (totalPaise / today * days / step).round() * step);
  }

  /// How many days the whole bill has.
  final int days;

  /// Days until its billing date.
  final int closesIn;

  /// What it had come to at the end of each day, today last.
  final List<int> growth;

  /// What it reaches by its billing date at this pace; null in its first
  /// days, or with nothing spent.
  final int? pacePaise;

  /// The bill before it; null when that had nothing on it.
  final int? lastPaise;
}
