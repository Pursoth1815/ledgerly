import '../ledger/banks.dart';
import '../ledger/ledger_types.dart';
import 'capture_types.dart';
import 'pairing.dart';

/// Whether [item] tells of a card bill from the card's side: the card's own
/// "payment received", or the app that paid it (owner, 30 Nov 2026).
bool isCardSideBill(InboxItem item) => item.kind == InboxKind.cardPayment && item.method == PaymentMethod.creditCard;

/// The second messages about one card bill, each with the first one's id.
/// The card and the app that paid it can both say so, and they show as one
/// card bill, never two (owner, 30 Nov 2026).
///
/// They must be for the same card and amount, within [pairWindow], and be
/// one of each: two messages of the same sort are two bills. When more than
/// one could be the same bill, nothing is joined, as for pairs.
///
/// [waiting] is what waits; [answered] is what was dismissed or saved, so a
/// message that comes after its bill was answered is known too. An answered
/// one is always the first. Both must leave out bills that already have a
/// copy, and the copies.
Map<String, String> billCopies(List<InboxItem> waiting, {List<InboxItem> answered = const []}) {
  final answeredIds = {for (final item in answered) item.id};
  final bills = [...waiting, ...answered].where(isCardSideBill).toList();
  final same = [
    for (final app in bills.where((item) => item.isFromBillApp))
      for (final card in bills.where((item) => !item.isFromBillApp))
        if (_sameBill(app, card)) (app, card),
  ];
  final count = <String, int>{};
  for (final (app, card) in same) {
    count.update(app.id, (n) => n + 1, ifAbsent: () => 1);
    count.update(card.id, (n) => n + 1, ifAbsent: () => 1);
  }
  final copies = <String, String>{};
  for (final (app, card) in same) {
    if (count[app.id] != 1 || count[card.id] != 1) continue;
    final (appDone, cardDone) = (answeredIds.contains(app.id), answeredIds.contains(card.id));
    if (appDone && cardDone) continue;
    // The one that came first stays, so its notification does not change.
    final appFirst = appDone || (!cardDone && app.receivedAt.isBefore(card.receivedAt));
    final (first, second) = appFirst ? (app, card) : (card, app);
    copies[second.id] = first.id;
  }
  return copies;
}

bool _sameBill(InboxItem a, InboxItem b) =>
    a.amountPaise == b.amountPaise && a.receivedAt.difference(b.receivedAt).abs() <= pairWindow && _sameCard(a, b);

/// The same saved card. Before it is saved, the same bank and last four
/// digits; a message with fewer digits is not guessed.
bool _sameCard(InboxItem a, InboxItem b) {
  if (a.accountId != null || b.accountId != null) return a.accountId == b.accountId;
  return a.last4?.length == 4 && a.last4 == b.last4 && _bank(a) != null && _bank(a) == _bank(b);
}

String? _bank(InboxItem item) => item.senderCode == null ? null : bankCodeOfSender(item.senderCode!);
