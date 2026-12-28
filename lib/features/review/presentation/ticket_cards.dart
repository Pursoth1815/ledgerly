import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/ticket_inbox.dart';
import '../../../core/capture_inbox/ticket_types.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../tickets/tickets.dart';
import 'review_parts.dart';

/// Opens a ticket SMS as "Check this ticket" (mockup T5). The trip sheet
/// belongs to Tickets, so `app/` passes it in (architecture rule 3).
typedef OpenTicketReview = Future<void> Function(BuildContext context, TicketDraft draft);

/// Saves a ticket SMS that says everything a ticket needs, with Undo. Says
/// whether it was saved.
Future<bool> saveTicket(BuildContext context, WidgetRef ref, TicketDraft ticket) async {
  final tickets = ref.read(ticketInboxProvider);
  final ({String tripId, Trip? before}) saved;
  try {
    saved = await tickets.saveAsRead(ticket);
  } on TravelException {
    if (context.mounted) {
      showLoopdToast(context, 'Could not save this one. Tap it to review.', kind: LoopdToastKind.problem);
    }
    return false;
  }
  if (!context.mounted) return true;
  showLoopdToast(
    context,
    '${saved.before == null ? 'Saved ticket' : 'Saved changes to'} ${ticket.from} → ${ticket.to}',
    action: 'Undo',
    onAction: () =>
        undoInboxAction(context, () => tickets.undoSave(ticket.id, tripId: saved.tripId, before: saved.before)),
  );
  return true;
}

/// Takes a ticket SMS out of the inbox, with Undo.
Future<bool> deleteTicket(BuildContext context, WidgetRef ref, TicketDraft ticket) async {
  final tickets = ref.read(ticketInboxProvider);
  await tickets.delete(ticket.id);
  if (!context.mounted) return true;
  showLoopdToast(
    context,
    'Deleted the ticket SMS',
    action: 'Undo',
    onAction: () => undoInboxAction(context, () => tickets.restore(ticket.id)),
    kind: LoopdToastKind.deleted,
  );
  return true;
}

/// One ticket SMS (mockup T4): where, when and the seat. Orange when the SMS
/// does not say something a ticket needs.
class TicketCard extends StatelessWidget {
  const TicketCard({required this.ticket, this.clock = DateTime.now, super.key});

  final TicketDraft ticket;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = clock();
    final ask = ticket.isMissing;
    final train = ticket.kind == TripKind.train;
    final route = switch ((ticket.from, ticket.to)) {
      (final from?, final to?) => '$from → $to',
      _ => null,
    };
    final received = shortTripDay(ticket.receivedAt, now);
    final pasted = ticket.senderCode == null;
    final label = train
        ? '${['Train', ?ticket.number].join(' ')} · ${pasted ? 'pasted' : 'railway SMS'} · $received'
        : '${['Bus · ${ticket.operator ?? 'SMS'}', ?ticket.number].join(' ')} · ${pasted ? 'pasted' : 'SMS'} · $received';
    final when = switch ((ticket.date, ticket.departMinute)) {
      (final day?, final minute?) => '${tripDay(day, now)} · ${departText(minute)}',
      (final day?, null) => '${tripDay(day, now)} · time?',
      _ => 'Day and time?',
    };
    final whenAsks = ticket.departsAt == null;
    final (seatLabel, seat) = _seat(ticket);
    return Semantics(
      container: true,
      label: [label, route ?? 'from and to not given', when, if (ask) 'needs your review'].join(', '),
      child: Container(
        padding: const EdgeInsets.all(LoopdSpace.lg),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.section),
          border: Border.all(color: ask ? c.review : c.line, width: ask ? 1.5 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.travel, borderRadius: BorderRadius.circular(16)),
                    child: TripIcon(kind: ticket.kind, color: c.onAccent),
                  ),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          route ?? 'From and to?',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.bodyStrong.copyWith(
                            color: route == null ? c.review : c.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
                decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Departs', style: LoopdType.caption.copyWith(color: c.textMuted)),
                          const SizedBox(height: 2),
                          Text(
                            when,
                            style: LoopdType.bodyStrong.copyWith(
                              color: whenAsks ? c.review : c.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: LoopdSpace.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(seatLabel, style: LoopdType.caption.copyWith(color: c.textMuted)),
                        const SizedBox(height: 2),
                        Text(
                          seat,
                          style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The right-hand side of the card: the first passenger's coach and
  /// seat, or their status, or a bus's number.
  static (String, String) _seat(TicketDraft ticket) {
    String withClass(String text) => [text, ?ticket.travelClass].join(' · ');
    return switch (ticket) {
      TicketDraft(kind: TripKind.train, coach: final coach?, seat: final seat?) => (
        'Coach and seat',
        withClass([coach, seat, ?ticket.berth].join(' / ')),
      ),
      TicketDraft(kind: TripKind.train, seatStatus: final status?) => ('Status', withClass(status)),
      TicketDraft(kind: TripKind.train) => ('Class', ticket.travelClass ?? '—'),
      TicketDraft(extras: TicketExtras(vehicle: final vehicle?)) => ('Bus number', vehicle),
      TicketDraft(seat: final seat?) => ('Seat', seat),
      _ => ('PNR', ticket.reference),
    };
  }
}
