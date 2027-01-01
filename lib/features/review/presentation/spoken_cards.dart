import 'package:command_parser/command_parser.dart' show ReviewCommand, WaitingCard, cardsSaid;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/ticket_types.dart';
import '../../../core/ledger/banks.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/shows/show_types.dart';
import '../../../core/travel/travel_types.dart';
import '../../expenses/expenses.dart';
import 'review_look.dart';
import 'waiting.dart';

/// A card of the Review Inbox to choose by a tap (canvas 42f): its [id] is its
/// [waitingKey].
class SpokenCard {
  const SpokenCard({required this.id, required this.title, required this.fact, this.amount});

  final String id;
  final String title;
  final String fact;
  final String? amount;
}

/// The cards waiting now that [said] means: the readings of one line, the best
/// first (owner, 1 Jan 2027). Only a [sure] one is accepted or deleted without
/// asking which.
Future<({List<SpokenCard> cards, bool sure})> findSpokenCards(
  ProviderContainer container,
  List<ReviewCommand> said, {
  required DateTime now,
}) async {
  final ledger = container.read(ledgerEngineProvider);
  final accounts = {
    for (final account in [
      ...await ledger.accounts(AccountKind.bank),
      ...await ledger.accounts(AccountKind.creditCard),
    ])
      account.id: account,
  };
  final waiting = {
    for (final one in waitingOf(await container.read(captureInboxEngineProvider).view())) waitingKey(one): one,
  };
  final (:cards, :sure) = cardsSaid(said, [
    for (final MapEntry(key: id, value: one) in waiting.entries) _named(id, one, accounts),
  ]);
  return (cards: [for (final card in cards) _shown(card.id, waiting[card.id]!, accounts, now)], sure: sure);
}

/// What [one] can be called.
WaitingCard _named(String id, Object one, Map<String, LedgerAccount> accounts) {
  WaitingCard money(InboxItem item, String what) {
    final account = accounts[item.accountId];
    return WaitingCard(
      id: id,
      amountPaise: item.amountPaise,
      categoryId: item.categoryId,
      words: [
        what,
        ?item.payee,
        if (item.method == PaymentMethod.creditCard) 'card',
        if (item.method == PaymentMethod.upi) 'upi',
        ?account?.nickname,
        ?account?.bankName,
        if (account?.bankCode case final code?) ?bankOfCode(code)?.name,
      ].join(' '),
    );
  }

  return switch (one) {
    final InboxItem item => money(item, itemTitle(item)),
    final InboxPair pair => money(pair.out, '${pairTitle(pair)} ${accounts[pair.into?.accountId]?.nickname ?? ''}'),
    SamePayment(:final item) => money(item, itemTitle(item)),
    final TicketDraft ticket => WaitingCard(
      id: id,
      words: '${ticket.kind.name} ticket ${ticket.operator ?? ''} ${ticket.from ?? ''} ${ticket.to ?? ''}',
    ),
    final ShowTicket show => WaitingCard(id: id, words: 'show ticket ${show.title} ${show.venue}'),
    _ => throw ArgumentError.value(one),
  };
}

SpokenCard _shown(String id, Object one, Map<String, LedgerAccount> accounts, DateTime now) {
  SpokenCard money(InboxItem item, String title) => SpokenCard(
    id: id,
    title: title,
    fact: [
      whenText(item.occurredAt, now: now),
      ?(item.method == PaymentMethod.upi ? 'UPI' : accounts[item.accountId]?.nickname),
    ].join(', '),
    amount: formatRupees(item.amountPaise),
  );
  return switch (one) {
    final InboxItem item => money(item, itemTitle(item)),
    final InboxPair pair => money(pair.out, pairTitle(pair)),
    SamePayment(:final item) => money(item, itemTitle(item)),
    final TicketDraft ticket => SpokenCard(
      id: id,
      title: ticket.from == null || ticket.to == null ? 'Ticket' : '${ticket.from} to ${ticket.to}',
      fact: ticket.kind == TripKind.train ? 'Train ticket' : 'Bus ticket',
    ),
    final ShowTicket show => SpokenCard(id: id, title: show.title, fact: 'Show ticket'),
    _ => throw ArgumentError.value(one),
  };
}
