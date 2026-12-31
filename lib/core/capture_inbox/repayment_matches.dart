import '../ledger/ledger_types.dart';
import '../ledger/lending_types.dart';
import 'capture_types.dart';
import 'own_name.dart';

/// Money in from someone who may be paying back. Only ever a suggestion:
/// people share names, so the owner always confirms.
class RepaymentMatch {
  const RepaymentMatch(this.item, this.person);

  final InboxItem item;
  final LendingPerson person;

  /// What [person] would still owe after it; null when it is more than they
  /// owe.
  int? get owedAfterPaise => item.amountPaise > person.owedPaise ? null : person.owedPaise - item.amountPaise;
}

/// The single items in [items] that came from someone who owes money, by
/// name. A whole name is better than part of one. When two people fit equally
/// well, neither is suggested.
List<RepaymentMatch> matchRepayments(List<InboxItem> items, LendingReport lending) {
  final owing = lending.owing;
  return [
    for (final item in items)
      if (item.kind == InboxKind.moneyIn)
        if (personNamed(item.payee, owing) case final person?) RepaymentMatch(item, person),
  ];
}

/// Who money sent to a person may be paying back: someone the owner owes,
/// by name (round 48). Only ever a suggestion, as in [matchRepayments].
LendingPerson? matchPayBack(InboxItem item, LendingReport lending) =>
    item.kind == InboxKind.spend ? personNamed(item.payee, lending.owed) : null;

/// The one person in [people] a message's [payee] is, by whole words, as the
/// owner's own name is matched; a whole name is better than part of one. Null
/// when no one fits, or two people fit equally well.
LendingPerson? personNamed(String? payee, List<LendingPerson> people) {
  for (final wanted in [NameMatch.full, NameMatch.part]) {
    final fits = [
      for (final person in people)
        if (matchName(person.name, payee) == wanted) person,
    ];
    if (fits.length == 1) return fits.single;
    if (fits.length > 1) return null;
  }
  return null;
}

/// Money in that may be money paid back, so the Review Inbox asks "Is this
/// lending?" (owner, 6 Dec 2026). The owner asked for every credit to ask,
/// even when the message names no one, so this leaves out only what cannot
/// be a loan coming back: a [repayments] card already asks about it, the name
/// is the owner's own, or the message or name is plainly a refund, salary,
/// interest or a company.
List<InboxItem> matchLendingQuestions(List<InboxItem> items, List<RepaymentMatch> repayments, {String? ownName}) {
  final matched = {for (final match in repayments) match.item.id};
  return [
    for (final item in items)
      if (item.kind == InboxKind.moneyIn && !matched.contains(item.id) && mayBeLending(item, ownName: ownName)) item,
  ];
}

/// Whether money in could be a person paying back. See [matchLendingQuestions].
bool mayBeLending(InboxItem item, {String? ownName}) {
  // Money onto a card is a refund.
  if (item.kind != InboxKind.moneyIn || item.method == PaymentMethod.creditCard) return false;
  final payee = item.payee;
  if (payee != null && matchName(ownName, payee) == NameMatch.full) return false;
  final words = '${payee ?? ''} ${item.body ?? ''}'.toLowerCase();
  return !_notLending.hasMatch(words);
}

/// Words that say money in is not from a person.
final _notLending = RegExp(
  r'\b(refund(ed)?|revers(al|ed)|cash ?back|interest|salary|sal cr|dividend|reward|'
  r'pvt|ltd|limited|llp|technologies|services|insurance|mutual fund)\b',
);
