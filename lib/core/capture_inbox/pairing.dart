import '../ledger/ledger_types.dart';
import 'capture_types.dart';
import 'own_name.dart';

/// Two messages pair only when they arrive within this long of each other
/// (owner, 21 Nov 2026).
const pairWindow = Duration(days: 3);

/// Puts the waiting [items] together into pairs: the two messages of one
/// card bill, or of one transfer between the owner's own accounts (ADR 0007).
/// Nothing is stored: the pairs always follow from what is waiting.
///
/// Both halves must be in saved accounts, for the same amount, within
/// [pairWindow]. The strongest evidence is used first. When more than one
/// message could be the other half, nothing is paired (owner, 30 Nov 2026);
/// a payment left like that is marked, so it is never a one-tap save.
///
/// [dismissed] is money that arrived and was dismissed on its own. Dismissing
/// it says it is not spending, not that it never came, so it can still be
/// the other half: otherwise the money going out would look like an ordinary
/// payment (owner, 30 Nov 2026).
///
/// A payment sent to [ownName] is a possible self transfer even with no
/// second message (owner, 30 Nov 2026): a bank may name only the person.
///
/// A card bill the bank names with no card's message to pair it with is
/// shown too, to ask which card (owner, 30 Nov 2026).
///
/// What the owner said they lent is kept apart, and is never half of a pair.
///
/// [split] holds what the owner answered: (id, id) says that item is a
/// payment, so it is never asked about again, and (out, in) says those two
/// are not a pair.
InboxView pairUp(
  List<InboxItem> waiting, {
  String? ownName,
  List<InboxItem> dismissed = const [],
  Set<(String, String)> split = const {},
}) {
  final items = [
    for (final item in waiting)
      if (!item.isLent) item,
  ];
  bool open(InboxItem item) => !split.contains((item.id, item.id));
  final names = {
    for (final item in items)
      if (item.kind == InboxKind.spend && !_onCard(item) && open(item)) item.id: matchOwnName(ownName, item.payee),
  };
  NameMatch nameOf(InboxItem item) => names[item.id] ?? NameMatch.none;

  final edges = <_Edge>[
    for (final out in items.where((item) => _leftABank(item) && open(item)))
      for (final into in [...items, ...dismissed].where(_arrived))
        if (!split.contains((out.id, into.id))) ?_edge(out, into, named: nameOf(out) != NameMatch.none),
  ];

  final paired = <String>{};
  // Had more than one other half at a stronger level: never paired below it.
  final unclear = <String>{};
  final pairs = <InboxPair>[];
  for (final evidence in PairEvidence.values) {
    final level = [
      for (final e in edges)
        if (e.evidence == evidence && !paired.contains(e.out.id) && !paired.contains(e.into.id)) e,
    ];
    final count = <String, int>{};
    for (final e in level) {
      count.update(e.out.id, (n) => n + 1, ifAbsent: () => 1);
      count.update(e.into.id, (n) => n + 1, ifAbsent: () => 1);
    }
    for (final e in level) {
      final only = count[e.out.id] == 1 && count[e.into.id] == 1;
      if (only && !unclear.contains(e.out.id) && !unclear.contains(e.into.id)) {
        pairs.add(InboxPair(out: e.out, into: e.into, kind: e.kind, evidence: evidence, nameMatch: nameOf(e.out)));
        paired.addAll([e.out.id, e.into.id]);
      }
    }
    for (final e in level) {
      if (!paired.contains(e.out.id)) unclear.addAll([e.out.id, e.into.id]);
    }
  }

  // Sent to the owner's name, with no second message to pair it with.
  for (final item in items) {
    if (paired.contains(item.id) || nameOf(item) == NameMatch.none) continue;
    pairs.add(
      InboxPair(
        out: item,
        into: null,
        kind: PairKind.transfer,
        evidence: PairEvidence.yourName,
        nameMatch: nameOf(item),
      ),
    );
    paired.add(item.id);
  }

  // A bill the bank names, with no card's message to pair it with.
  for (final item in items) {
    if (paired.contains(item.id) || !_billFromABank(item) || !open(item)) continue;
    pairs.add(InboxPair(out: item, into: null, kind: PairKind.cardBill, evidence: PairEvidence.bankSays));
    paired.add(item.id);
  }

  // Spending that could still be one half of something.
  final maybe = {
    for (final e in edges)
      if (!paired.contains(e.out.id) && !paired.contains(e.into.id)) e.out.id,
  };
  return InboxView(
    items: [
      for (final item in items)
        if (!paired.contains(item.id))
          item.kind == InboxKind.spend && maybe.contains(item.id) ? item.asMaybeTransfer() : item,
    ],
    pairs: pairs..sort((a, b) => b.newest.compareTo(a.newest)),
    lent: [
      for (final item in waiting)
        if (item.isLent) item,
    ],
  );
}

class _Edge {
  const _Edge(this.out, this.into, this.kind, this.evidence);

  final InboxItem out;
  final InboxItem into;
  final PairKind kind;
  final PairEvidence evidence;
}

bool _onCard(InboxItem item) => item.method == PaymentMethod.creditCard;

/// A card bill told by the bank that paid it, whether or not the account is
/// saved. The card's own message says the bill was received.
bool _billFromABank(InboxItem item) =>
    item.kind == InboxKind.cardPayment && item.method?.fundingKind == AccountKind.bank;

/// Money out of a saved bank account: a payment, or a bill the bank named.
bool _leftABank(InboxItem item) =>
    item.accountId != null &&
    item.method?.fundingKind == AccountKind.bank &&
    (item.kind == InboxKind.spend || item.kind == InboxKind.cardPayment);

/// Money into a saved bank account, or a bill paid on a saved card. Other
/// money onto a card is a refund, never the other half of a bill.
bool _arrived(InboxItem item) =>
    item.accountId != null && item.kind == (_onCard(item) ? InboxKind.cardPayment : InboxKind.moneyIn);

_Edge? _edge(InboxItem out, InboxItem into, {required bool named}) {
  if (out.amountPaise != into.amountPaise || out.accountId == into.accountId) return null;
  if (out.receivedAt.difference(into.receivedAt).abs() > pairWindow) return null;
  // What the bank called a card bill does not go into a bank account.
  if (out.kind == InboxKind.cardPayment && !_onCard(into)) return null;
  final kind = _onCard(into) ? PairKind.cardBill : PairKind.transfer;
  final reference = _reference(out);
  final evidence = reference != null && reference == _reference(into)
      ? PairEvidence.sameReference
      : out.kind == InboxKind.cardPayment && into.kind == InboxKind.cardPayment
      ? PairEvidence.bothSides
      : named && kind == PairKind.transfer
      ? PairEvidence.yourName
      : PairEvidence.sameAmount;
  return _Edge(out, into, kind, evidence);
}

/// The bank's reference, when it looks like one. A word read by mistake can
/// never make a pair sure.
String? _reference(InboxItem item) {
  final reference = item.reference?.toUpperCase();
  return reference != null && looksLikeReference(reference) ? reference : null;
}

/// Whether [reference] has enough digits to be a bank's, and not a word.
bool looksLikeReference(String reference) => RegExp(r'\d').allMatches(reference).length >= 6;
