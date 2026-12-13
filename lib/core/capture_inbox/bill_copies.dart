import '../ledger/banks.dart';
import '../ledger/ledger_types.dart';
import 'capture_types.dart';
import 'pairing.dart';

/// Whether [item] tells of a card bill from the card's side: the card's own
/// "payment received", or the app that paid it (owner, 30 Nov 2026).
bool isCardSideBill(InboxItem item) => item.kind == InboxKind.cardPayment && item.method == PaymentMethod.creditCard;

/// The second messages about one card bill, each with the first one's id.
/// The card and the app that paid it can both say so, and they show as one
/// card bill, never two (owner, 30 Nov 2026). An SMS and its email are one
/// message told twice, so they are joined first (owner, 13 Dec 2026: RBL's
/// "payment received" came by SMS and by email, and the email waited as a
/// card of its own; ICICI's email came hours after its SMS).
///
/// The app's and the card's must be for the same card and amount, within
/// [pairWindow], and be one of each: two messages of the same sort are two
/// bills, unless one is the other's SMS or email, also within [pairWindow]:
/// a bank's email can come hours after its SMS. When more than one could be
/// the same bill, nothing is joined, as for pairs.
///
/// [waiting] is what waits; [answered] is what was dismissed or saved, so a
/// message that comes after its bill was answered is known too. An answered
/// one is always the first. Both must leave out bills that already have a
/// copy, and the copies.
Map<String, String> billCopies(List<InboxItem> waiting, {List<InboxItem> answered = const []}) {
  final answeredIds = {for (final item in answered) item.id};
  final bills = [...waiting, ...answered].where(isCardSideBill).toList();
  final copies = <String, String>{};
  // The same message by SMS and by email: the one told second is the copy.
  _join(
    [
      for (final (i, a) in bills.indexed)
        for (final b in bills.skip(i + 1))
          if (a.isFromBillApp == b.isFromBillApp && _toldBy(a) != _toldBy(b) && _sameTwice(a, b)) (a, b),
    ],
    answeredIds,
    copies,
  );
  final left = [
    for (final item in bills)
      if (!copies.containsKey(item.id)) item,
  ];
  _join(
    [
      for (final app in left.where((item) => item.isFromBillApp))
        for (final card in left.where((item) => !item.isFromBillApp))
          if (_sameBill(app, card)) (app, card),
    ],
    answeredIds,
    copies,
  );
  return copies;
}

/// Adds to [copies] each of [same] whose two have no other match: the
/// second as the copy of the first. The one answered, or else the one that
/// came first, stays, so its notification does not change.
void _join(List<(InboxItem, InboxItem)> same, Set<String> answeredIds, Map<String, String> copies) {
  final count = <String, int>{};
  for (final (a, b) in same) {
    count.update(a.id, (n) => n + 1, ifAbsent: () => 1);
    count.update(b.id, (n) => n + 1, ifAbsent: () => 1);
  }
  for (final (a, b) in same) {
    if (count[a.id] != 1 || count[b.id] != 1) continue;
    final (aDone, bDone) = (answeredIds.contains(a.id), answeredIds.contains(b.id));
    if (aDone && bDone) continue;
    final aFirst = aDone || (!bDone && a.receivedAt.isBefore(b.receivedAt));
    final (first, second) = aFirst ? (a, b) : (b, a);
    copies[second.id] = first.id;
  }
}

/// How a message came: by SMS, by email or pasted.
String _toldBy(InboxItem item) => item.isEmail ? 'email' : (item.isPasted ? 'paste' : 'sms');

bool _sameTwice(InboxItem a, InboxItem b) => _sameBill(a, b);

bool _sameBill(InboxItem a, InboxItem b) =>
    a.amountPaise == b.amountPaise && a.receivedAt.difference(b.receivedAt).abs() <= pairWindow && _sameCard(a, b);

/// The same saved card. Before it is saved, the same bank and last four
/// digits; a message with fewer digits is not guessed.
bool _sameCard(InboxItem a, InboxItem b) {
  if (a.accountId != null || b.accountId != null) return a.accountId == b.accountId;
  return a.last4?.length == 4 && a.last4 == b.last4 && _bank(a) != null && _bank(a) == _bank(b);
}

String? _bank(InboxItem item) => item.senderCode == null ? null : bankCodeOfSender(item.senderCode!);
