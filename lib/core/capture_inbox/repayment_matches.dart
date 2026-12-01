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
        if (_whoPaid(item.payee, owing) case final person?) RepaymentMatch(item, person),
  ];
}

LendingPerson? _whoPaid(String? payee, List<LendingPerson> owing) {
  for (final wanted in [NameMatch.full, NameMatch.part]) {
    final fits = [
      for (final person in owing)
        if (matchName(person.name, payee) == wanted) person,
    ];
    if (fits.length == 1) return fits.single;
    if (fits.length > 1) return null;
  }
  return null;
}
