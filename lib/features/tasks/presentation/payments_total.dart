import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'task_text.dart';

/// The next 30 days' payments at the top of Later (mockup 25b): the total,
/// the next one, and a thin line with a dot on each payment day in its
/// category's colour.
class PaymentsTotal extends StatelessWidget {
  const PaymentsTotal({
    required this.ahead,
    required this.totalPaise,
    required this.categories,
    required this.now,
    super.key,
  });

  static const days = 30;

  /// [TaskLists.paymentsAhead]; never empty.
  final List<(DateTime, Task)> ahead;

  /// What to show, which counts down when one is paid.
  final int totalPaise;
  final List<LedgerCategory> categories;
  final DateTime now;

  /// The first one after today, or today's when there is no other.
  String get _next {
    final today = taskDay(now);
    final (day, payment) = ahead.firstWhere((entry) => entry.$1.isAfter(today), orElse: () => ahead.first);
    final when = switch (day) {
      _ when day == today => 'today',
      _ when day == DateTime(today.year, today.month, today.day + 1) => 'tomorrow',
      _ => weekdayDate(day),
    };
    return 'Next: ${payment.title}, $when';
  }

  Color _dot(LoopdColors c, Task payment) {
    final category = categories.where((k) => k.id == payment.categoryId).firstOrNull;
    return category == null ? c.textPrimary : LoopdCategoryColours.expenseAt(category.colour);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = taskDay(now);
    final last = DateTime(today.year, today.month, today.day + days - 1);
    // Whole days, whatever the clocks do.
    int daysFrom(DateTime day) =>
        DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    final small = LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600);
    final light = Theme.of(context).brightness == Brightness.light;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Color.alphaBlend(c.notesTint, c.background),
          borderRadius: BorderRadius.circular(LoopdRadius.section),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Next $days days', style: LoopdType.small.copyWith(color: c.notes)),
            Text(
              formatRupees(totalPaise),
              style: LoopdType.display.copyWith(
                fontSize: 40,
                letterSpacing: -1,
                height: 1.25,
                color: c.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              _next,
              style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            ExcludeSemantics(
              child: SizedBox(
                height: 10,
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 4,
                        height: 2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.notes.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                      for (final (day, payment) in ahead)
                        Positioned(
                          left: (box.maxWidth - 10) * daysFrom(day) / (days - 1),
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _dot(c, payment),
                              shape: BoxShape.circle,
                              border: light ? Border.all(color: c.textPrimary.withValues(alpha: 0.35)) : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: LoopdSpace.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Today', style: small),
                Text(shortDate(last), style: small),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
