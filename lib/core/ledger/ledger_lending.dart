part of 'ledger_engine.dart';

/// Lending (proposal section 6): money lent is never spending, and money paid
/// back is never income. Each loan is its own account, so a repayment's
/// shares are in its postings.
extension LedgerLending on LedgerEngine {
  /// Money lent to the person called [person], who is added when they are
  /// new. A bank account gives UPI, unless the SMS named another [method];
  /// Cash gives Cash. A detected payment passes its [id] (ADR 0007).
  Future<String> recordLoan({
    required String person,
    required int amountPaise,
    required String fromAccountId,
    required DateTime occurredAt,
    PaymentMethod? method,
    String? about,
    String? note,
    String? id,
  }) => _db.transaction(() async {
    _positive(amountPaise);
    final personId = await _personCalled(person);
    final loanId = _newId();
    await _db
        .into(_db.accounts)
        .insert(AccountsCompanion.insert(id: loanId, kind: AccountKind.loan.db, name: 'Loan', createdAt: _now));
    await _db.into(_db.loans).insert(LoansCompanion.insert(accountId: loanId, personId: personId));
    return _create(
      LedgerEntry(
        kind: TransactionKind.loan,
        method: await _methodFor(fromAccountId, method),
        occurredAt: occurredAt,
        merchant: about,
        note: note,
        postings: {loanId: amountPaise, fromAccountId: -amountPaise},
      ),
      id: id,
    );
  });

  /// Changes a loan. It stays with the same person, and cannot go below what
  /// was already paid back or written off.
  Future<void> editLoan(
    String id, {
    required int amountPaise,
    required String fromAccountId,
    required DateTime occurredAt,
    String? about,
    String? note,
  }) => _db.transaction(() async {
    _positive(amountPaise);
    final (row, shares) = await _lendingRow(id, TransactionKind.loan);
    return _replace(
      id,
      LedgerEntry(
        kind: TransactionKind.loan,
        method: await _methodFor(fromAccountId, PaymentMethod.fromDb(row.paymentMethod!)),
        occurredAt: occurredAt,
        merchant: about,
        note: note,
        postings: {shares.keys.single: amountPaise, fromAccountId: -amountPaise},
      ),
      action: 'edit',
    );
  });

  /// Money [personId] paid back. It pays the oldest loan first, or [loanId]
  /// and then the oldest. Never more than they owe.
  Future<String> recordRepayment({
    required String personId,
    required int amountPaise,
    required String toAccountId,
    required DateTime occurredAt,
    PaymentMethod? method,
    String? loanId,
    String? note,
    String? id,
  }) => _db.transaction(() async {
    _positive(amountPaise);
    final shares = shareRepayment(amountPaise, await _openLoans(personId), first: loanId);
    return _create(
      LedgerEntry(
        kind: TransactionKind.repayment,
        method: await _methodFor(toAccountId, method),
        occurredAt: occurredAt,
        note: note,
        postings: {toAccountId: amountPaise, for (final share in shares.entries) share.key: -share.value},
      ),
      id: id,
    );
  });

  /// Changes a repayment. It stays with the same person. When neither its
  /// amount nor its loan changes, it keeps its shares.
  Future<void> editRepayment(
    String id, {
    required int amountPaise,
    required String toAccountId,
    required DateTime occurredAt,
    String? loanId,
    String? note,
  }) => _db.transaction(() async {
    _positive(amountPaise);
    final (row, old) = await _lendingRow(id, TransactionKind.repayment);
    final oldAmount = old.values.fold(0, (sum, paise) => sum + paise);
    final oldLoan = old.length == 1 ? old.keys.single : null;
    final personId = (await _dao.getLoan(old.keys.first))!.personId;
    final shares = amountPaise == oldAmount && loanId == oldLoan
        ? old
        : shareRepayment(amountPaise, await _openLoans(personId, excluding: id), first: loanId);
    return _replace(
      id,
      LedgerEntry(
        kind: TransactionKind.repayment,
        method: await _methodFor(toAccountId, PaymentMethod.fromDb(row.paymentMethod!)),
        occurredAt: occurredAt,
        note: note,
        postings: {toAccountId: amountPaise, for (final share in shares.entries) share.key: -share.value},
      ),
      action: 'edit',
    );
  });

  /// Closes everything [personId] still owes, without a repayment.
  Future<String> writeOff(String personId) => _db.transaction(() async {
    final now = _clock();
    final open = await _openLoans(personId);
    final total = open.fold(0, (sum, loan) => sum + loan.left);
    _positive(total);
    return _create(
      LedgerEntry(
        kind: TransactionKind.writeOff,
        occurredAt: now,
        postings: {SystemAccounts.writeOff: total, for (final loan in open) loan.id: -loan.left},
      ),
    );
  });

  /// Everything lent, as it changes.
  Stream<LendingReport> watchLending() => _dao.watchLedgerChanges().asyncMap((_) => lending());

  /// The same, read once.
  Future<LendingReport> lending() async {
    final people = await _dao.allPeople();
    final byPerson = <String, List<LoanPosting>>{};
    for (final posting in await _dao.loanPostings()) {
      (byPerson[posting.personId] ??= []).add(posting);
    }
    final accounts = <String, LedgerAccount?>{};
    for (final id in {...byPerson.values.expand((list) => list).map((posting) => posting.accountId).nonNulls}) {
      accounts[id] = await getAccount(id);
    }
    return LendingReport([
      for (final person in people)
        if (byPerson[person.id] case final postings?) _personOf(person, postings, accounts),
    ]);
  }

  static LendingPerson _personOf(Person person, List<LoanPosting> postings, Map<String, LedgerAccount?> accounts) {
    final byTransaction = <String, List<LoanPosting>>{};
    final left = <String, int>{};
    for (final posting in postings) {
      (byTransaction[posting.transactionId] ??= []).add(posting);
      left.update(posting.loanId, (paise) => paise + posting.paise, ifAbsent: () => posting.paise);
    }
    var owed = 0;
    final entries = <LendingEntry>[];
    for (final MapEntry(key: id, value: parts) in byTransaction.entries) {
      final first = parts.first;
      final change = parts.fold(0, (sum, part) => sum + part.paise);
      owed += change;
      entries.add(
        LendingEntry(
          id: id,
          kind: first.kind,
          personId: person.id,
          amountPaise: change.abs(),
          occurredAt: first.occurredAt,
          revision: first.revision,
          shares: {for (final part in parts) part.loanId: part.paise.abs()},
          owedAfterPaise: owed,
          about: first.about,
          note: first.note,
          account: accounts[first.accountId],
          isEdited: first.isEdited,
        ),
      );
    }
    return LendingPerson(
      id: person.id,
      name: person.name,
      entries: entries,
      open: [
        for (final entry in entries)
          if (entry.kind == TransactionKind.loan)
            if (left[entry.shares.keys.single] case final paise? when paise > 0)
              OpenLoan(entry: entry, leftPaise: paise),
      ],
    );
  }

  // --- Inside ---------------------------------------------------------------

  /// The person with this name, ignoring case and extra spaces, or a new one.
  Future<String> _personCalled(String name) async {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) throw const LedgerException(LedgerFailure.invalidPerson);
    final known = (await _dao.allPeople()).where((person) => person.name.toLowerCase() == clean.toLowerCase());
    if (known.isNotEmpty) return known.first.id;
    final id = _newId();
    await _db.into(_db.people).insert(PeopleCompanion.insert(id: id, name: clean, createdAt: _now));
    return id;
  }

  /// [said] when it fits the account, such as net banking from an SMS.
  /// Otherwise Cash for Cash, and UPI for a bank account.
  Future<PaymentMethod> _methodFor(String accountId, PaymentMethod? said) async {
    final account = await _dao.getAccount(accountId) ?? (throw const LedgerException(LedgerFailure.notFound));
    if (said != null && said.fundingKind.db == account.kind) return said;
    return account.kind == AccountKind.cash.db ? PaymentMethod.cash : PaymentMethod.upi;
  }

  /// A live loan or repayment, with loan id → how much of it is on that loan.
  Future<(LedgerTransaction, Map<String, int>)> _lendingRow(String id, TransactionKind kind) async {
    final row = await _dao.getTransaction(id);
    if (row == null || row.deletedAt != null || row.kind != kind.db) {
      throw const LedgerException(LedgerFailure.notFound);
    }
    final postings = await _dao.getPostings(id);
    final kinds = await _dao.accountKinds(postings.keys);
    return (
      row,
      {
        for (final MapEntry(key: account, value: paise) in postings.entries)
          if (kinds[account] == AccountKind.loan) account: paise.abs(),
      },
    );
  }

  /// [personId]'s loans with something left, oldest first.
  Future<List<({String id, int left})>> _openLoans(String personId, {String? excluding}) async {
    final left = <String, int>{};
    final oldestFirst = <String>[];
    for (final posting in await _dao.loanPostings(personId: personId, excluding: excluding)) {
      left.update(posting.loanId, (paise) => paise + posting.paise, ifAbsent: () => posting.paise);
      if (posting.kind == TransactionKind.loan) oldestFirst.add(posting.loanId);
    }
    return [
      for (final id in oldestFirst)
        if (left[id]! > 0) (id: id, left: left[id]!),
    ];
  }

  /// Checks every loan in [accountIds] after a change. Whatever changed it (a
  /// save, an edit, a delete or an Undo), less than nothing is never owed, and
  /// nothing comes before the loan. Other accounts are left out.
  Future<void> _checkLoans(Iterable<String> accountIds) async {
    final kinds = await _dao.accountKinds(accountIds);
    for (final id in accountIds.toSet()) {
      if (kinds[id] != AccountKind.loan) continue;
      final problem = _loanProblem(await _dao.loanPostings(loanId: id));
      if (problem != null) throw LedgerException(problem);
    }
  }

  static LedgerFailure? _loanProblem(List<LoanPosting> postings) {
    if (postings.isEmpty) return null;
    final loan = postings.where((posting) => posting.kind == TransactionKind.loan).firstOrNull;
    if (loan == null) return LedgerFailure.loanHasRepayments;
    if (postings.fold(0, (sum, posting) => sum + posting.paise) < 0) return LedgerFailure.moreThanOwed;
    if (postings.any((posting) => posting.localDate.compareTo(loan.localDate) < 0)) return LedgerFailure.beforeLoan;
    return null;
  }
}

/// Everything lent, as it changes, for every Lending screen.
@riverpod
Stream<LendingReport> lendingReport(Ref ref) => ref.watch(ledgerEngineProvider).watchLending();
