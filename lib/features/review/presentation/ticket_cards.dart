import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/ticket_inbox.dart';
import '../../../core/capture_inbox/ticket_types.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../travel/travel.dart';
import 'review_parts.dart';

/// Opens a ticket SMS as "Check this ticket" (mockup T5). The trip sheet
/// belongs to Travel, so `app/` passes it in (architecture rule 3).
typedef OpenTicketReview = Future<void> Function(BuildContext context, TicketDraft draft);

/// The Review Inbox's Tickets section (mockup T4): one card for each ticket
/// SMS, newest first.
class TicketSection extends StatelessWidget {
  const TicketSection({required this.tickets, required this.onReview, this.clock = DateTime.now, super.key});

  final List<TicketDraft> tickets;
  final OpenTicketReview onReview;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      label: 'Tickets, ${tickets.length}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: c.travel, shape: BoxShape.circle),
              ),
              const SizedBox(width: LoopdSpace.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Tickets', style: LoopdType.small.copyWith(color: c.textPrimary)),
                ),
              ),
              Text('${tickets.length}', style: LoopdType.small.copyWith(color: c.textMuted)),
            ],
          ),
          for (final ticket in tickets) ...[
            const SizedBox(height: 10),
            TicketCard(key: ValueKey(ticket.id), ticket: ticket, onReview: onReview, clock: clock),
          ],
        ],
      ),
    );
  }
}

/// One ticket SMS (mockup T4): where, when and the seat, with the bin and
/// Review only, never Looks Good: the SMS has no ticket PDF (owner, 3 Dec
/// 2026). Orange when the SMS does not say something a ticket needs.
///
/// Without [onReview] it is the paste sheet's preview, with no buttons.
class TicketCard extends ConsumerWidget {
  const TicketCard({required this.ticket, this.onReview, this.clock = DateTime.now, super.key});

  final TicketDraft ticket;
  final OpenTicketReview? onReview;
  final DateTime Function() clock;

  static const deleteKey = ValueKey('ticket-delete');
  static const reviewKey = ValueKey('ticket-review');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            if (onReview case final onReview?) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  LoopdRoundButton(
                    key: deleteKey,
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete from the inbox',
                    background: c.dangerTint,
                    foreground: c.danger,
                    size: 48,
                    iconSize: 20,
                    onTap: () => _delete(context, ref),
                  ),
                  const SizedBox(width: LoopdSpace.sm),
                  Expanded(
                    child: LoopdButton(
                      key: reviewKey,
                      label: 'Review',
                      accent: ask ? c.review : c.travel,
                      onTap: () => onReview(context, ticket),
                    ),
                  ),
                ],
              ),
            ],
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

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final tickets = ref.read(ticketInboxProvider);
    await tickets.delete(ticket.id);
    if (!context.mounted) return;
    showLoopdToast(
      context,
      'Deleted the ticket SMS',
      action: 'Undo',
      onAction: () => undoInboxAction(context, () => tickets.restore(ticket.id)),
      kind: LoopdToastKind.deleted,
    );
  }
}
