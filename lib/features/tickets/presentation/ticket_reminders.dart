import 'package:flutter/material.dart';

import '../../../core/reminders/journey_reminders.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'ticket_tone.dart';
import 'tickets_parts.dart';

/// The Reminders list on a ticket's page (mockup `Ticket.dc.html`, 6b and
/// 6c; round 23): the ticket on the lock screen 15 minutes before. The
/// reminder with a countdown 2 hours before was removed (owner, 12 Dec 2026).
/// Without exact alarms it comes 10 minutes earlier, and it says so.
class TicketReminders extends StatelessWidget {
  const TicketReminders({required this.trip, required this.exact, required this.tone, super.key});

  final Trip trip;
  final TicketTone tone;

  /// Whether Android lets Loopd ring at an exact minute.
  final bool exact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final time = ticketTime(trip, exact: exact);
    if (time == null) return const SizedBox.shrink();
    final rows = [
      (
        title: 'Ticket on lock screen',
        sub: '${exact ? 15 : 25} minutes before · stays until Done',
        time: weekdayTime(time),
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
                          decoration: BoxDecoration(color: row.last ? tone.solid : tone.tint, shape: BoxShape.circle),
                          child: Icon(Icons.notifications_active_outlined, size: 16, color: onTicketSolid),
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
                            color: row.last ? tone.accent : c.textSecondary,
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
            'The ticket stays on the lock screen until you press Done.',
            style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
