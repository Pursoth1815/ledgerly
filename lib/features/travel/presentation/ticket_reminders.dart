import 'package:flutter/material.dart';

import '../../../core/reminders/journey_reminders.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'travel_parts.dart';

/// The Reminders list on a ticket's page (mockup `Ticket.dc.html`, 6b and
/// 6c; round 23): the reminder with a countdown 2 hours before, then the
/// ticket on the lock screen 15 minutes before. Without exact alarms both
/// come 10 minutes earlier, and it says so.
class TicketReminders extends StatelessWidget {
  const TicketReminders({required this.trip, required this.exact, super.key});

  final Trip trip;

  /// Whether Android lets Loopd ring at an exact minute.
  final bool exact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final times = journeyTimes(trip, exact: exact);
    if (times == null) return const SizedBox.shrink();
    final rows = [
      (
        title: 'Reminder with a countdown',
        sub: exact ? '2 hours before departure' : '2 hours 10 minutes before departure',
        time: weekdayTime(times.reminder),
        last: false,
      ),
      (
        title: 'Ticket on lock screen',
        sub: '${exact ? 15 : 25} minutes before · stays until Done',
        time: weekdayTime(times.ticket),
        last: true,
      ),
    ];
    return Semantics(
      container: true,
      label: 'Reminders',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Reminders', style: LoopdType.small.copyWith(color: c.textMuted)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 6),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                for (final (index, row) in rows.indexed)
                  Container(
                    constraints: const BoxConstraints(minHeight: 62),
                    decoration: BoxDecoration(
                      border: index < rows.length - 1 ? Border(bottom: BorderSide(color: c.line)) : null,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: row.last ? c.travel : c.travelTint, shape: BoxShape.circle),
                          child: Text(
                            '${index + 1}',
                            style: LoopdType.small.copyWith(
                              color: row.last ? c.onAccent : c.travel,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(row.title, style: LoopdType.label.copyWith(color: c.textPrimary)),
                                const SizedBox(height: 2),
                                Text(
                                  row.sub,
                                  style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: LoopdSpace.sm),
                        Text(
                          row.time,
                          style: LoopdType.small.copyWith(
                            color: row.last ? c.travel : c.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'The final notice stays on the lock screen until you press Done.',
            style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
