import 'package:flutter/widgets.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/ticket_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/shows/show_types.dart';
import '../../../design_system/loopd_colors.dart';
import '../../tickets/tickets.dart';
import 'review_look.dart';

/// Everything waiting, in the one order Today's fan and the Review Inbox
/// share, so the card in front on Today is the first one there: payments and
/// self transfers newest first, then "Same payment?", tickets and shows. What
/// was lent is last, and only in the inbox.
///
/// Each is an [InboxItem], [InboxPair], [SamePayment], [TicketDraft] or
/// [ShowTicket].
List<Object> waitingOf(InboxView view) {
  DateTime at(Object one) => switch (one) {
    InboxItem(:final occurredAt) => occurredAt,
    final InboxPair pair => pair.newest,
    _ => throw ArgumentError.value(one),
  };
  final money = <Object>[...view.pairs, ...view.items];
  // Dart's sort may swap two of the same time, so their place decides.
  final place = {for (final (i, one) in money.indexed) one: i};
  money.sort(
    (a, b) => switch (at(b).compareTo(at(a))) {
      0 => place[a]!.compareTo(place[b]!),
      final order => order,
    },
  );
  return [...money, ...view.same, ...view.tickets, ...view.shows, ...view.lent];
}

String waitingKey(Object one) => switch (one) {
  InboxItem(:final id) => 'item-$id',
  InboxPair(:final out) => 'pair-${out.id}',
  SamePayment(:final item) => 'same-${item.id}',
  TicketDraft(:final id) => 'ticket-$id',
  ShowTicket(:final id) => 'show-$id',
  _ => throw ArgumentError.value(one),
};

/// What it is, for screen readers.
String waitingLabel(Object one) => switch (one) {
  final InboxItem item =>
    '${itemTitle(item)}, ${formatRupees(item.amountPaise)}'
        '${item.state == InboxState.needsLook ? ', needs your review' : ''}',
  final InboxPair pair => '${pairTitle(pair)}, ${formatRupees(pair.out.amountPaise)}',
  SamePayment(:final item) => 'Same payment? ${formatRupees(item.amountPaise)}',
  TicketDraft(:final from?, :final to?) => 'Ticket, $from to $to',
  TicketDraft() => 'Ticket',
  ShowTicket(:final title) => 'Show ticket, $title',
  _ => throw ArgumentError.value(one),
};

/// A plain card in its colour: BookMyShow's red, District's purple, Travel's
/// colour for a train or bus, and grey for money. The Review Inbox's small
/// cards show money in [money]'s colour instead.
BoxDecoration waitingPaper(Object one, LoopdColors c, {Color? money}) => switch (one) {
  final ShowTicket show => BoxDecoration(gradient: showGradient(show)),
  TicketDraft() => BoxDecoration(color: c.travel),
  _ when money != null => BoxDecoration(color: money),
  _ => BoxDecoration(
    color: c.surfaceRaised,
    border: Border.all(color: c.line),
  ),
};
