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
    this.about,
    this.note,
    this.accountId,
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

  /// Lent (+), or paid back or written off (−).
  final int paise;

  /// The bank account, or Cash, the money went from or came into. Null when
  /// it was written off.
  final String? accountId;
  final bool isEdited;
}

/// A loan, a repayment or a write-off in someone's history.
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
  });

  final String id;

  /// [TransactionKind.loan], repayment or writeOff.
  final TransactionKind kind;
  final String personId;

  /// Always positive.
  final int amountPaise;
  final DateTime occurredAt;
  final int revision;

  /// Loan id → how much of [amountPaise] is on it.
  final Map<String, int> shares;

  /// What the person still owed after this.
  final int owedAfterPaise;

  /// What a loan was for.
  final String? about;
  final String? note;

  /// Where the money went from or came into: only a label, because Loopd
  /// keeps no balances (owner, 1 Dec 2026). A removed account keeps its name.
  final LedgerAccount? account;

  /// Changed since it was saved, so a correction is never hidden.
  final bool isEdited;
}

/// A loan with something still owed.
class OpenLoan {
  const OpenLoan({required this.entry, required this.leftPaise});

  final LendingEntry entry;
  final int leftPaise;

  String get id => entry.shares.keys.single;
  int get lentPaise => entry.amountPaise;
  int get backPaise => lentPaise - leftPaise;
}

/// Someone, with what they still owe and everything behind it.
class LendingPerson {
  const LendingPerson({required this.id, required this.name, required this.open, required this.entries});

  final String id;
  final String name;

  /// Oldest first, which is how they are paid back.
  final List<OpenLoan> open;

  /// Oldest first.
  final List<LendingEntry> entries;

  int get owedPaise => open.fold(0, (sum, loan) => sum + loan.leftPaise);

  /// Lent in the open loans, and how much of that came back. Loans that are
  /// closed are left out, so these two always differ by [owedPaise].
  int get lentPaise => open.fold(0, (sum, loan) => sum + loan.lentPaise);
  int get backPaise => lentPaise - owedPaise;

  LendingEntry? get lastRepayment => entries.where((entry) => entry.kind == TransactionKind.repayment).lastOrNull;
}

/// Everything lent. Every Lending screen reads this one report.
class LendingReport {
  const LendingReport(this.people);

  final List<LendingPerson> people;

  /// Who owes something, the largest amount first.
  List<LendingPerson> get owing => [
    for (final person in people)
      if (person.owedPaise > 0) person,
  ]..sort((a, b) => b.owedPaise.compareTo(a.owedPaise));

  /// Who has nothing left to pay.
  List<LendingPerson> get settled => [
    for (final person in people)
      if (person.owedPaise == 0) person,
  ];

  int get owedPaise => people.fold(0, (sum, person) => sum + person.owedPaise);
  int get lentPaise => people.fold(0, (sum, person) => sum + person.lentPaise);
  int get backPaise => lentPaise - owedPaise;

  LendingPerson? person(String? id) => people.where((person) => person.id == id).firstOrNull;

  LendingEntry? entry(String? id) =>
      people.expand((person) => person.entries).where((entry) => entry.id == id).firstOrNull;
}
