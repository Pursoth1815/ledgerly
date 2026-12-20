part of 'ledger_engine.dart';

/// Lending and borrowing (proposal section 6): money lent is never spending,
/// and money paid back is never income; money borrowed is never income, and
/// paying it back is never spending. Each loan and each debt is its own
/// account, so a repayment's shares are in its postings. What was lent and
/// what was borrowed from one person offset each other only in the report:
/// the postings keep both.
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
    final loanId = await _openSide(await _personCalled(person), debt: false);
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
        // A friend's share of a split bill stays part of it.
        splitOf: row.splitOf,
        postings: {shares.keys.single: amountPaise, fromAccountId: -amountPaise},
      ),
      action: 'edit',
    );
  });

  /// Money [personId] paid back. It pays the oldest loan first, or [loanId]
  /// and then the oldest. Never more than they owe, with what the owner
  /// borrowed from them taken off.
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
    await _withinNet(personId, amountPaise, debt: false);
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
    if (amountPaise > oldAmount) await _withinNet(personId, amountPaise, debt: false, excluding: id);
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

  /// Closes everything [personId] still owes, without a repayment: what is
  /// left once what the owner borrowed from them is taken off, from the
  /// oldest loan. A debt the owner owes is never written off (round 48).
  Future<String> writeOff(String personId) => _db.transaction(() async {
    final now = _clock();
    final total = await _net(personId);
    _positive(total);
    final shares = shareRepayment(total, await _openLoans(personId));
    return _create(
      LedgerEntry(
        kind: TransactionKind.writeOff,
        occurredAt: now,
        postings: {SystemAccounts.writeOff: total, for (final share in shares.entries) share.key: -share.value},
      ),
    );
  });

  /// Money borrowed from the person called [person], who is added when they
  /// are new. It came into a bank account (UPI, unless the SMS named another
  /// [method]) or Cash. A detected payment passes its [id] (ADR 0007).
  Future<String> recordBorrow({
    required String person,
    required int amountPaise,
    required String intoAccountId,
    required DateTime occurredAt,
    PaymentMethod? method,
    String? about,
    String? note,
    String? id,
  }) => _db.transaction(() async {
    _positive(amountPaise);
    final debtId = await _openSide(await _personCalled(person), debt: true);
    return _create(
      LedgerEntry(
        kind: TransactionKind.borrow,
        method: await _methodFor(intoAccountId, method),
        occurredAt: occurredAt,
        merchant: about,
        note: note,
        postings: {intoAccountId: amountPaise, debtId: -amountPaise},
      ),
      id: id,
    );
  });

  /// Changes a borrowing. It stays with the same person, and cannot go below
  /// what was already paid back.
  Future<void> editBorrow(
    String id, {
    required int amountPaise,
    required String intoAccountId,
    required DateTime occurredAt,
    String? about,
    String? note,
  }) => _db.transaction(() async {
    _positive(amountPaise);
    final (row, shares) = await _lendingRow(id, TransactionKind.borrow);
    return _replace(
      id,
      LedgerEntry(
        kind: TransactionKind.borrow,
        method: await _methodFor(intoAccountId, PaymentMethod.fromDb(row.paymentMethod!)),
        occurredAt: occurredAt,
        merchant: about,
        note: note,
        postings: {intoAccountId: amountPaise, shares.keys.single: -amountPaise},
      ),
      action: 'edit',
    );
  });

  /// Money the owner paid back to [personId]. It pays the oldest borrowing
  /// first, or [debtId] and then the oldest. Never more than the owner owes,
  /// with what they lent [personId] taken off.
  Future<String> recordPayBack({
    required String personId,
    required int amountPaise,
    required String fromAccountId,
    required DateTime occurredAt,
    PaymentMethod? method,
    String? debtId,
    String? note,
    String? id,
  }) => _db.transaction(() async {
    _positive(amountPaise);
    await _withinNet(personId, amountPaise, debt: true);
    final shares = shareRepayment(amountPaise, await _openLoans(personId, debt: true), first: debtId);
    return _create(
      LedgerEntry(
        kind: TransactionKind.payBack,
        method: await _methodFor(fromAccountId, method),
        occurredAt: occurredAt,
        note: note,
        postings: {fromAccountId: -amountPaise, ...shares},
      ),
      id: id,
    );
  });

  /// Changes money paid back to someone. It stays with the same person. When
  /// neither its amount nor its borrowing changes, it keeps its shares.
  Future<void> editPayBack(
    String id, {
    required int amountPaise,
    required String fromAccountId,
    required DateTime occurredAt,
    String? debtId,
    String? note,
  }) => _db.transaction(() async {
    _positive(amountPaise);
    final (row, old) = await _lendingRow(id, TransactionKind.payBack);
    final oldAmount = old.values.fold(0, (sum, paise) => sum + paise);
    final oldDebt = old.length == 1 ? old.keys.single : null;
    final personId = (await _dao.getLoan(old.keys.first))!.personId;
    if (amountPaise > oldAmount) await _withinNet(personId, amountPaise, debt: true, excluding: id);
    final shares = amountPaise == oldAmount && debtId == oldDebt
        ? old
        : shareRepayment(amountPaise, await _openLoans(personId, debt: true, excluding: id), first: debtId);
    return _replace(
      id,
      LedgerEntry(
        kind: TransactionKind.payBack,
        method: await _methodFor(fromAccountId, PaymentMethod.fromDb(row.paymentMethod!)),
        occurredAt: occurredAt,
        note: note,
        postings: {fromAccountId: -amountPaise, ...shares},
      ),
      action: 'edit',
    );
  });

  /// Everything lent and borrowed, as it changes.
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
      owed += first.isDebt ? -change : change;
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
          splitOf: first.splitOf,
        ),
      );
    }
    List<OpenLoan> side(TransactionKind opening) => [
      for (final entry in entries)
        if (entry.kind == opening)
          if (left[entry.shares.keys.single] case final paise? when paise > 0) OpenLoan(entry: entry, leftPaise: paise),
    ];
    final (loans, debts) = (side(TransactionKind.loan), side(TransactionKind.borrow));
    // Lent and borrowed offset each other, oldest first on both sides.
    final total = (
      loans.fold(0, (sum, loan) => sum + loan.leftPaise),
      debts.fold(0, (sum, debt) => sum + debt.leftPaise),
    );
    final offset = total.$1 < total.$2 ? total.$1 : total.$2;
    return LendingPerson(
      id: person.id,
      name: person.name,
      entries: entries,
      open: _offset(loans, offset),
      debts: _offset(debts, offset),
      offsetPaise: offset,
    );
  }

  /// [open] with [paise] taken off, oldest first; one that reaches nothing
  /// is left out.
  static List<OpenLoan> _offset(List<OpenLoan> open, int paise) {
    final out = <OpenLoan>[];
    var rest = paise;
    for (final loan in open) {
      final taken = rest < loan.leftPaise ? rest : loan.leftPaise;
      rest -= taken;
      if (loan.leftPaise > taken) out.add(OpenLoan(entry: loan.entry, leftPaise: loan.leftPaise - taken));
    }
    return out;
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
  /// Otherwise Cash for Cash, Credit Card for a card (a split bill's share),
  /// and UPI for a bank account.
  Future<PaymentMethod> _methodFor(String accountId, PaymentMethod? said) async {
    final account = await _dao.getAccount(accountId) ?? (throw const LedgerException(LedgerFailure.notFound));
    if (said != null && said.fundingKind.db == account.kind) return said;
    return switch (AccountKind.fromDb(account.kind)) {
      AccountKind.cash => PaymentMethod.cash,
      AccountKind.creditCard => PaymentMethod.creditCard,
      _ => PaymentMethod.upi,
    };
  }

  /// A live loan, borrowing or money paid back, with loan or debt id → how
  /// much of it is on that one.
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
          if (kinds[account] == AccountKind.loan || kinds[account] == AccountKind.debt) account: paise.abs(),
      },
    );
  }

  /// [personId]'s loans with something left, or with [debt] their
  /// borrowings, oldest first. Nothing is offset here.
  Future<List<({String id, int left})>> _openLoans(String personId, {bool debt = false, String? excluding}) async {
    final left = <String, int>{};
    final oldestFirst = <String>[];
    for (final posting in await _dao.loanPostings(personId: personId, excluding: excluding)) {
      if (posting.isDebt != debt) continue;
      left.update(posting.loanId, (paise) => paise + posting.paise, ifAbsent: () => posting.paise);
      if (posting.kind case TransactionKind.loan || TransactionKind.borrow) oldestFirst.add(posting.loanId);
    }
    return [
      for (final id in oldestFirst)
        if (left[id]! > 0) (id: id, left: left[id]!),
    ];
  }

  /// What [personId] owes the owner, with what the owner borrowed from them
  /// taken off; less than nothing when the owner owes them.
  Future<int> _net(String personId, {String? excluding}) async {
    final lent = await _openLoans(personId, excluding: excluding);
    final borrowed = await _openLoans(personId, debt: true, excluding: excluding);
    int sum(List<({String id, int left})> open) => open.fold(0, (sum, loan) => sum + loan.left);
    return sum(lent) - sum(borrowed);
  }

  /// Money paid back can only be what is owed once both sides are offset:
  /// what [personId] owes for a repayment, what the owner owes them with
  /// [debt].
  Future<void> _withinNet(String personId, int paise, {required bool debt, String? excluding}) async {
    final net = await _net(personId, excluding: excluding);
    if (paise > (debt ? -net : net)) throw const LedgerException(LedgerFailure.moreThanOwed);
  }

  /// A new loan, or with [debt] a new debt, of [personId]'s: its own
  /// account, linked to them.
  Future<String> _openSide(String personId, {required bool debt}) async {
    final id = _newId();
    final kind = debt ? AccountKind.debt : AccountKind.loan;
    await _db
        .into(_db.accounts)
        .insert(AccountsCompanion.insert(id: id, kind: kind.db, name: debt ? 'Debt' : 'Loan', createdAt: _now));
    await _db.into(_db.loans).insert(LoansCompanion.insert(accountId: id, personId: personId));
    return id;
  }

  /// Checks every loan and debt in [accountIds] after a change. Whatever changed it (a
  /// save, an edit, a delete or an Undo), less than nothing is never owed, and
  /// nothing comes before the loan. Other accounts are left out.
  Future<void> _checkLoans(Iterable<String> accountIds) async {
    final kinds = await _dao.accountKinds(accountIds);
    for (final id in accountIds.toSet()) {
      if (kinds[id] != AccountKind.loan && kinds[id] != AccountKind.debt) continue;
      final problem = _loanProblem(await _dao.loanPostings(loanId: id));
      if (problem != null) throw LedgerException(problem);
    }
  }

  static LedgerFailure? _loanProblem(List<LoanPosting> postings) {
    if (postings.isEmpty) return null;
    final loan = postings
        .where((posting) => posting.kind == TransactionKind.loan || posting.kind == TransactionKind.borrow)
        .firstOrNull;
    if (loan == null) return LedgerFailure.loanHasRepayments;
    if (postings.fold(0, (sum, posting) => sum + posting.paise) < 0) return LedgerFailure.moreThanOwed;
    if (postings.any((posting) => posting.localDate.compareTo(loan.localDate) < 0)) return LedgerFailure.beforeLoan;
    return null;
  }
}

/// Everything lent and borrowed, as it changes, for every Dues screen.
@riverpod
Stream<LendingReport> lendingReport(Ref ref) => ref.watch(ledgerEngineProvider).watchLending();
