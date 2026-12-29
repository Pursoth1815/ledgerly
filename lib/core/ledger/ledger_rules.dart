import '../errors/app_exception.dart';
import 'ledger_types.dart';

/// The fixed shape of every kind of transaction (ADR 0006, proposal
/// section 13). Pure functions, so every rule is tested on its own.
///
/// [kinds] gives the kind of each account in the entry's postings.
void checkEntry(LedgerEntry entry, Map<String, AccountKind> kinds) {
  final postings = entry.postings;
  if (postings.length < 2) throw const LedgerException(LedgerFailure.tooFewPostings);
  if (postings.values.any((paise) => paise == 0)) throw const LedgerException(LedgerFailure.invalidAmount);
  if (postings.values.fold<int>(0, (sum, paise) => sum + paise) != 0) {
    throw const LedgerException(LedgerFailure.unbalanced);
  }

  // The accounts by kind, with their amounts.
  AccountKind kindOf(String id) => kinds[id] ?? (throw const LedgerException(LedgerFailure.notFound));
  final entries = postings.entries.toList();
  Iterable<MapEntry<String, int>> where(bool Function(AccountKind) test) =>
      entries.where((posting) => test(kindOf(posting.key)));

  void shape(bool ok) {
    if (!ok) throw const LedgerException(LedgerFailure.wrongShape);
  }

  void noMethod() {
    if (entry.method != null) throw const LedgerException(LedgerFailure.methodMismatch);
  }

  /// The one non-category posting must be the method's kind of account.
  void methodFits(MapEntry<String, int> funding) {
    final method = entry.method;
    if (method == null || kindOf(funding.key) != method.fundingKind) {
      throw const LedgerException(LedgerFailure.methodMismatch);
    }
  }

  // Only a loan can be a friend's share of a split bill.
  if (entry.splitOf != null && entry.kind != TransactionKind.loan) shape(false);
  // Only an expense can be someone else's.
  if (entry.notMine && entry.kind != TransactionKind.expense) shape(false);

  switch (entry.kind) {
    case TransactionKind.expense:
      // Category +amount, funding −amount.
      shape(entries.length == 2);
      final category = where((kind) => kind == AccountKind.category);
      final funding = where((kind) => kind.holdsMoney);
      shape(category.length == 1 && funding.length == 1);
      shape(category.single.value > 0 && funding.single.value < 0);
      methodFits(funding.single);

    case TransactionKind.refund:
      // Destination +amount, the original's category −amount.
      if (entry.refundOf == null) throw const LedgerException(LedgerFailure.refundWithoutOriginal);
      shape(entries.length == 2);
      final category = where((kind) => kind == AccountKind.category);
      final destination = where((kind) => kind.holdsMoney);
      shape(category.length == 1 && destination.length == 1);
      shape(category.single.value < 0 && destination.single.value > 0);
      methodFits(destination.single);

    case TransactionKind.income:
      // Bank or cash +amount, income −amount.
      noMethod();
      shape(entries.length == 2);
      final income = where((kind) => kind == AccountKind.income);
      final into = where((kind) => kind == AccountKind.bank || kind == AccountKind.cash);
      shape(income.length == 1 && into.length == 1 && income.single.value < 0);

    case TransactionKind.transfer:
      // Between your own bank accounts and Cash in hand, such as an ATM
      // withdrawal. Never spending.
      noMethod();
      shape(entries.length == 2);
      shape(
        entries.every((posting) => kindOf(posting.key) == AccountKind.bank || kindOf(posting.key) == AccountKind.cash),
      );

    case TransactionKind.cardPayment:
      // Card +amount (the bill is paid), bank −amount. A settlement, not
      // spending.
      noMethod();
      shape(entries.length == 2);
      final card = where((kind) => kind == AccountKind.creditCard);
      final bank = where((kind) => kind == AccountKind.bank);
      shape(card.length == 1 && bank.length == 1 && card.single.value > 0);

    case TransactionKind.adjustment:
      // A visible correction outside spending, such as Update count.
      noMethod();
      shape(entries.length == 2);
      shape(where((kind) => kind == AccountKind.adjustment).length == 1);
      shape(where((kind) => kind.holdsMoney).length == 1);

    case TransactionKind.openingBalance:
      noMethod();
      shape(entries.length == 2);
      shape(where((kind) => kind == AccountKind.opening).length == 1);
      shape(where((kind) => kind.holdsMoney).length == 1);

    case TransactionKind.loan:
      // Loan +amount, bank or cash −amount. Never spending. A friend's share
      // of a split bill may also be on the card the bill was paid with.
      shape(entries.length == 2);
      final loan = where((kind) => kind == AccountKind.loan);
      final from = where(
        (kind) =>
            kind == AccountKind.bank ||
            kind == AccountKind.cash ||
            (kind == AccountKind.creditCard && entry.splitOf != null),
      );
      shape(loan.length == 1 && from.length == 1 && loan.single.value > 0);
      methodFits(from.single);

    case TransactionKind.repayment:
      // Bank or cash +amount, one or more loans −their share. Never income.
      final loans = where((kind) => kind == AccountKind.loan);
      final into = where((kind) => kind == AccountKind.bank || kind == AccountKind.cash);
      shape(into.length == 1 && loans.length == entries.length - 1);
      shape(loans.every((posting) => posting.value < 0));
      methodFits(into.single);

    case TransactionKind.writeOff:
      // Written off +amount, one or more loans −what was left. Never
      // spending, and no money moved.
      noMethod();
      final loans = where((kind) => kind == AccountKind.loan);
      final off = where((kind) => kind == AccountKind.writeOff);
      shape(off.length == 1 && loans.length == entries.length - 1);
      shape(loans.every((posting) => posting.value < 0));

    case TransactionKind.borrow:
      // Bank or cash +amount, the debt −amount. Never income.
      shape(entries.length == 2);
      final debt = where((kind) => kind == AccountKind.debt);
      final into = where((kind) => kind == AccountKind.bank || kind == AccountKind.cash);
      shape(debt.length == 1 && into.length == 1 && debt.single.value < 0);
      methodFits(into.single);

    case TransactionKind.payBack:
      // Bank or cash −amount, one or more debts +their share. Never
      // spending.
      final debts = where((kind) => kind == AccountKind.debt);
      final from = where((kind) => kind == AccountKind.bank || kind == AccountKind.cash);
      shape(from.length == 1 && debts.length == entries.length - 1);
      shape(debts.every((posting) => posting.value > 0));
      methodFits(from.single);
  }
}

/// Shares a repayment of [paise] between [open] loans, oldest first: loan id
/// → its share. The loan [first], when chosen, is paid before the others.
Map<String, int> shareRepayment(int paise, List<({String id, int left})> open, {String? first}) {
  final shares = <String, int>{};
  var rest = paise;
  for (final loan in [...open.where((loan) => loan.id == first), ...open.where((loan) => loan.id != first)]) {
    if (rest == 0) break;
    if (loan.left <= 0) continue;
    final share = rest < loan.left ? rest : loan.left;
    shares[loan.id] = share;
    rest -= share;
  }
  if (rest > 0) throw const LedgerException(LedgerFailure.moreThanOwed);
  return shares;
}

/// The amount of an expense: what went into its category.
int expenseAmount(Map<String, int> postings, Map<String, AccountKind> kinds) =>
    postings.entries.where((posting) => kinds[posting.key] == AccountKind.category).single.value;

/// The amount of a refund: what came back to its destination.
int refundAmount(Map<String, int> postings, Map<String, AccountKind> kinds) =>
    postings.entries.where((posting) => kinds[posting.key]?.holdsMoney ?? false).single.value;
