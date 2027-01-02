import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'agenda_line.dart';

/// The next 30 days' payments at the top of Later (mockup 44): what is left
/// to pay, then each payment in turn with its icon, name and day. One paid
/// early turns into a green tick, and stays until its due day is over.
class PaymentsTotal extends StatelessWidget {
  const PaymentsTotal({
    required this.ahead,
    required this.paid,
    required this.leftPaise,
    required this.categories,
    required this.now,
    super.key,
  });

  /// [TaskLists.paymentsAhead], to pay.
  final List<(DateTime, Task)> ahead;

  /// [TaskLists.paidAhead]. One of the two is never empty.
  final List<Task> paid;

  /// What to show, which counts down when one is paid.
  final int leftPaise;
  final List<LedgerCategory> categories;
  final DateTime now;

  /// "4 payments", "3 payments left, ₹859 paid" or "₹13,268 paid, nothing left".
  String get _count {
    final done = '${formatRupees(paid.fold(0, (sum, task) => sum + task.shownPaise!))} paid';
    if (ahead.isEmpty) return '$done, nothing left';
    final count = ahead.length == 1 ? '1 payment' : '${ahead.length} payments';
    return paid.isEmpty ? count : '$count left, $done';
  }

  String _day(DateTime day) {
    final today = taskDay(now);
    if (day == today) return 'Today';
    if (day == DateTime(today.year, today.month, today.day + 1)) return 'Tomorrow';
    return shortDate(day);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final stops = [for (final task in paid) (task.due, task, true), for (final (day, task) in ahead) (day, task, false)]
      ..sort((a, b) => a.$1.compareTo(b.$1));
    const side = 12.0;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: AgendaLine.card(c), borderRadius: BorderRadius.circular(LoopdRadius.section)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('To pay in the next 30 days', style: LoopdType.small.copyWith(color: c.notes)),
                  Text(
                    ahead.isEmpty ? 'All paid' : formatRupees(leftPaise),
                    style: LoopdType.display.copyWith(
                      fontSize: 40,
                      letterSpacing: -1,
                      height: 1.25,
                      color: c.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    _count,
                    style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, box) {
                // Four fit. With more, a part of the next one shows that
                // they slide.
                final width = (box.maxWidth - 2 * side) / (stops.length > 4 ? 4.35 : 4);
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: side),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, (day, task, done)) in stops.indexed)
                        _Stop(
                          title: task.title,
                          day: done ? 'Paid' : _day(day),
                          paid: done,
                          category: categories.where((k) => k.id == task.categoryId).firstOrNull,
                          width: width,
                          // Green up to the last one paid.
                          line: i == stops.length - 1 ? null : done && stops[i + 1].$3,
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// One payment on the card, with the line to the next one.
class _Stop extends StatelessWidget {
  const _Stop({
    required this.title,
    required this.day,
    required this.paid,
    required this.category,
    required this.width,
    required this.line,
  });

  final String title;
  final String day;
  final bool paid;

  /// Null shows a plain ₹.
  final LedgerCategory? category;
  final double width;

  /// Whether the line to the next one is green; null on the last one.
  final bool? line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = LoopdType.caption.copyWith(fontSize: 13);
    return MergeSemantics(
      child: SizedBox(
        width: width,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            if (line case final green?)
              Positioned(
                left: width / 2 + AgendaLine.size / 2 + AgendaLine.gap,
                width: width - AgendaLine.size - 2 * AgendaLine.gap,
                top: AgendaLine.size / 2 - 1,
                height: 2,
                child: ColoredBox(color: AgendaLine.line(c, done: green)),
              ),
            Column(
              children: [
                AgendaPaymentCircle(category: category, paid: paid ? 1 : 0),
                const SizedBox(height: LoopdSpace.sm),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  day,
                  maxLines: 1,
                  style: small.copyWith(color: paid ? c.money : c.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
