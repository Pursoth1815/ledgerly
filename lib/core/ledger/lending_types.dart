import 'ledger_types.dart';

/// One loan's part of one live transaction, as the ledger reads it.
class LoanPosting {
  const LoanPosting({
    required this.transactionId,
    required this.kind,
    required this.occurredAt,
    required this.localDate,
    required this.revision,
    required this.loanId,
    required this.personId,
    required this.paise,
    required this.isEdited,
    this.isDebt = false,
    this.about,
    this.note,
    this.accountId,
    this.splitOf,
  });

  final String transactionId;
  final TransactionKind kind;

  /// Local time.
  final DateTime occurredAt;

  /// The local day, YYYY-MM-DD.
  final String localDate;

  /// What the loan was for.
  final String? about;
  final String? note;
  final int revision;
  final String loanId;
  final String personId;

  /// Lent or borrowed (+), or paid back or written off (−). A debt's posting
  /// is turned round, so both sides count the same way.
  final int paise;

  /// Money the owner borrowed, not money they lent.
  final bool isDebt;

  /// The bank account, card or Cash the money went from or came into. Null
  /// when it was written off.
  final String? accountId;
  final bool isEdited;

  /// For a friend's share of a split bill: the expense it belongs to.
  final String? splitOf;
}

/// A loan, a borrowing, money paid back either way, or a write-off in
/// someone's history.
class LendingEntry {
  const LendingEntry({
    required this.id,
    required this.kind,
    required this.personId,
    required this.amountPaise,
    required this.occurredAt,
    required this.revision,
    required this.shares,
    required this.owedAfterPaise,
    this.about,
    this.note,
    this.account,
    this.isEdited = false,
    this.splitOf,
  });

  final String id;

  /// [TransactionKind.loan], repayment, writeOff, borrow or payBack.
  final TransactionKind kind;
  final String personId;

  /// Always positive.
  final int amountPaise;
  final DateTime occurredAt;
  final int revision;

  /// Loan or debt id → how much of [amountPaise] is on it.
  final Map<String, int> shares;

  /// Where the two stood after this: what the person owed the owner (+), or
  /// what the owner owed them (−), lent and borrowed offset.
  final int owedAfterPaise;

  /// What a loan or a borrowing was for.
  final String? about;
  final String? note;

  /// Where the money went from or came into: only a label, because Loopd
  /// keeps no balances (owner, 1 Dec 2026). A removed account keeps its name.
  final LedgerAccount? account;

  /// Changed since it was saved, so a correction is never hidden.
  final bool isEdited;

  /// For a friend's share of a split bill: the expense it belongs to, which
  /// is where it is changed (round 49).
  final String? splitOf;

  /// Money the owner borrowed or paid back, not money they lent or got back.
  bool get isDebtSide => kind == TransactionKind.borrow || kind == TransactionKind.payBack;

  /// A loan or a borrowing, which money paid back is set against.
  bool get opens => kind == TransactionKind.loan || kind == TransactionKind.borrow;
}

/// A loan, or a borrowing, with something still owed.
class OpenLoan {
  const OpenLoan({required this.entry, required this.leftPaise});

  final LendingEntry entry;

  /// What is left once paid back, and once the other side is offset.
  final int leftPaise;

  String get id => entry.shares.keys.single;
  int get lentPaise => entry.amountPaise;
  int get backPaise => lentPaise - leftPaise;
}

/// Someone, with what is owed between the two and everything behind it.
/// What was lent and what was borrowed offset each other, so only one side
/// is ever left (round 48, owner, 19 Dec 2026): lent ₹2,400 and borrowed
/// ₹6,400 is "you owe ₹4,000".
class LendingPerson {
  const LendingPerson({
    required this.id,
    required this.name,
    required this.open,
    required this.entries,
    this.debts = const [],
    this.offsetPaise = 0,
  });

  final String id;
  final String name;

  /// Loans with something left, oldest first, which is how they are paid
  /// back.
  final List<OpenLoan> open;

  /// Borrowings with something left, oldest first.
  final List<OpenLoan> debts;

  /// Oldest first.
  final List<LendingEntry> entries;

  /// How much of what is left on each side the other side took off.
  final int offsetPaise;

  /// What is left lent to them and borrowed from them before offsetting.
  int get lentLeftPaise => owedPaise + offsetPaise;
  int get borrowedLeftPaise => youOwePaise + offsetPaise;

  /// What they owe the owner.
  int get owedPaise => open.fold(0, (sum, loan) => sum + loan.leftPaise);

  /// What the owner owes them.
  int get youOwePaise => debts.fold(0, (sum, debt) => sum + debt.leftPaise);

  /// Lent in the open loans, and how much of that came back. Loans that are
  /// closed are left out, so these two always differ by [owedPaise].
  int get lentPaise => open.fold(0, (sum, loan) => sum + loan.lentPaise);
  int get backPaise => lentPaise - owedPaise;

  /// The same for the open borrowings: these differ by [youOwePaise].
  int get borrowedPaise => debts.fold(0, (sum, debt) => sum + debt.lentPaise);
  int get paidBackPaise => borrowedPaise - youOwePaise;

  /// Whether the owner ever borrowed from them.
  bool get hasBorrowed => entries.any((entry) => entry.kind == TransactionKind.borrow);

  LendingEntry? get lastRepayment => entries.where((entry) => entry.kind == TransactionKind.repayment).lastOrNull;
}

/// Everything lent and borrowed. Every Dues screen reads this one report.
class LendingReport {
  const LendingReport(this.people);

  final List<LendingPerson> people;

  /// Who owes the owner something, the largest amount first.
  List<LendingPerson> get owing => [
    for (final person in people)
      if (person.owedPaise > 0) person,
  ]..sort((a, b) => b.owedPaise.compareTo(a.owedPaise));

  /// Who the owner owes something, the largest amount first.
  List<LendingPerson> get owed => [
    for (final person in people)
      if (person.youOwePaise > 0) person,
  ]..sort((a, b) => b.youOwePaise.compareTo(a.youOwePaise));

  /// Nothing left either way.
  List<LendingPerson> get settled => [
    for (final person in people)
      if (person.owedPaise == 0 && person.youOwePaise == 0) person,
  ];

  int get owedPaise => people.fold(0, (sum, person) => sum + person.owedPaise);
  int get youOwePaise => people.fold(0, (sum, person) => sum + person.youOwePaise);
  int get lentPaise => people.fold(0, (sum, person) => sum + person.lentPaise);
  int get backPaise => lentPaise - owedPaise;

  LendingPerson? person(String? id) => people.where((person) => person.id == id).firstOrNull;

  LendingEntry? entry(String? id) =>
      people.expand((person) => person.entries).where((entry) => entry.id == id).firstOrNull;
}
