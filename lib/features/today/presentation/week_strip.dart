import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_logo.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'today_date.dart';

/// This week, Monday to Sunday as in Money, with today in the logo's blue
/// (mockup `Main.dc.html`, option B; owner, 30 Nov 2026). It only shows the
/// date: no day can be tapped. A screen reader hears the date once.
class WeekStrip extends StatelessWidget {
  const WeekStrip({required this.today, super.key});

  final DateTime today;

  /// Marks today's day, for tests.
  static const todayKey = ValueKey('week-strip-today');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: todayDateLabel(today),
      child: Row(
        children: [
          for (final (i, day) in weekOf(today).indexed) ...[
            if (i > 0) const SizedBox(width: LoopdSpace.xs),
            Expanded(child: _day(day, c)),
          ],
        ],
      ),
    );
  }

  Widget _day(DateTime day, LoopdColors c) {
    final isToday = day.day == today.day;
    return Container(
      key: isToday ? todayKey : null,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: LoopdSpace.sm),
      decoration: BoxDecoration(
        color: isToday ? LoopdLogo.blue : null,
        borderRadius: BorderRadius.circular(LoopdRadius.inner),
      ),
      // Shrinks to its seventh of the row when the text is large.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          children: [
            Text(
              '${day.day}',
              style: LoopdType.amount.copyWith(
                color: isToday ? Colors.white : c.textSecondary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: LoopdSpace.xxs),
            Text(shortWeekday(day), style: LoopdType.micro.copyWith(color: isToday ? Colors.white : c.textMuted)),
          ],
        ),
      ),
    );
  }
}
