part of 'ledger_engine.dart';

/// Split a bill (Phase 11, part 4; round 49). The owner paid the whole bill:
/// their share is an expense, and each friend's share is a loan to that
/// friend, paid from the same bank account, card or Cash, linked to the
/// expense ([LedgerEntry.splitOf]). So spending counts only the owner's
/// share, Dues counts each friend's, and a card's bill still counts the
/// whole bill. The expense and its loans are saved, changed, deleted and
/// undone together.
extension LedgerSplit on LedgerEngine {
  /// Saves a bill of [billPaise] split with [shares]: the owner's share is
  /// what is left, and must be more than ₹0. A detected payment passes the
  /// [id] it was given when it was detected (ADR 0007). Returns the
  /// expense's id.
  Future<String> recordSplit({
    required int billPaise,
    required PaymentMethod method,
    required String fundingAccountId,
    required String categoryId,
    required DateTime occurredAt,
    required List<BillShare> shares,
    String? merchant,
    String? note,
    String? channel,
    String? id,
  }) => _db.transaction(() async {
    if (shares.isEmpty) throw const LedgerException(LedgerFailure.invalidSplit);
    final own = _ownShare(billPaise, shares);
    final operation = _newId();
    final expenseId = await _create(
      _expenseEntry(
        amountPaise: own,
        method: method,
        fundingAccountId: fundingAccountId,
        categoryId: categoryId,
        occurredAt: occurredAt,
        merchant: merchant,
        note: note,
        channel: channel,
      ),
      id: id,
      operation: operation,
    );
    for (final share in shares) {
      final loanId = await _openSide(await _personCalled(share.person), debt: false);
      await _create(
        _shareEntry(expenseId, loanId, share.amountPaise, method, fundingAccountId, occurredAt, merchant, channel),
        operation: operation,
      );
    }
    return expenseId;
  });

  /// Changes the split bill [id], or splits an expense that was not split.
  /// A friend already in it keeps their loan with its new share, which
  /// cannot go below what they paid back; a friend left out is taken out,
  /// unless they paid some back; a new friend gets a new loan. With no
  /// [shares] left it is a plain expense again.
  Future<void> editSplit(
    String id, {
    required int billPaise,
    required PaymentMethod method,
    required String fundingAccountId,
    required String categoryId,
    required DateTime occurredAt,
    required List<BillShare> shares,
    String? merchant,
    String? note,
    String? channel,
  }) => _db.transaction(() async {
    final own = _ownShare(billPaise, shares);
    final operation = _newId();
    await _replace(
      id,
      _expenseEntry(
        amountPaise: own,
        method: method,
        fundingAccountId: fundingAccountId,
        categoryId: categoryId,
        occurredAt: occurredAt,
        merchant: merchant,
        note: note,
        channel: channel,
      ),
      action: 'edit',
      operation: operation,
    );
    final byPerson = <String, (LedgerTransaction, String)>{};
    for (final row in await _dao.splitLoans(id)) {
      final loanId = (await _lendingRow(row.id, TransactionKind.loan)).$2.keys.single;
      byPerson[(await _dao.getLoan(loanId))!.personId] = (row, loanId);
    }
    final kept = <String>{};
    for (final share in shares) {
      final personId = await _personCalled(share.person);
      if (byPerson[personId] case (final row, final loanId)) {
        kept.add(row.id);
        await _replace(
          row.id,
          _shareEntry(id, loanId, share.amountPaise, method, fundingAccountId, occurredAt, merchant, channel, row.note),
          action: 'edit',
          operation: operation,
        );
      } else {
        final loanId = await _openSide(personId, debt: false);
        await _create(
          _shareEntry(id, loanId, share.amountPaise, method, fundingAccountId, occurredAt, merchant, channel),
          operation: operation,
        );
      }
    }
    for (final (row, _) in byPerson.values) {
      if (!kept.contains(row.id)) await _setDeleted(row, deleted: true, operation: operation);
    }
  });

  /// Spending rows from [fromDate] up to [toDate] (local days), each split
  /// bill with what its friends paid back and still owe, as Dues has them.
  Future<List<SpendingEntry>> _spendingEntries(String fromDate, String toDate) async {
    final entries = await _dao.spendingEntries(fromDate, toDate);
    if (!entries.any((e) => e.splitPaise > 0)) return entries;
    final states = await _splitStates();
    return [
      for (final e in entries)
        if (states[e.id] case final state? when e.splitPaise > 0)
          e.withSplit(backPaise: state.back, leftPaise: state.left)
        else
          e,
    ];
  }

  /// Split bill id → what its friends paid back and what they still owe.
  /// Paid back is what Dues no longer shows as owed: money received, or
  /// set against what the owner owed that friend. A write-off is neither,
  /// so it stays the owner's spending.
  Future<Map<String, ({int back, int left})>> _splitStates() async {
    final states = <String, ({int back, int left})>{};
    for (final person in (await lending()).people) {
      final open = {for (final loan in person.open) loan.entry.id: loan.leftPaise};
      final writtenOff = <String, int>{};
      for (final entry in person.entries) {
        if (entry.kind != TransactionKind.writeOff) continue;
        for (final MapEntry(key: loanId, value: paise) in entry.shares.entries) {
          writtenOff[loanId] = (writtenOff[loanId] ?? 0) + paise;
        }
      }
      for (final entry in person.entries) {
        final bill = entry.splitOf;
        if (bill == null || entry.kind != TransactionKind.loan) continue;
        final left = open[entry.id] ?? 0;
        final back = entry.amountPaise - left - (writtenOff[entry.shares.keys.single] ?? 0);
        final was = states[bill] ?? (back: 0, left: 0);
        states[bill] = (back: was.back + back, left: was.left + left);
      }
    }
    return states;
  }

  /// The friends' shares of the split bill [expenseId], in the order they
  /// were added; empty when it is not split.
  Future<List<SplitShare>> _splitShares(String expenseId) async {
    final names = {for (final person in await _dao.allPeople()) person.id: person.name};
    return [for (final row in await _dao.splitLoans(expenseId)) ?await _shareOf(row, names)];
  }

  Future<SplitShare?> _shareOf(LedgerTransaction row, Map<String, String> names) async {
    final (_, loan) = await _lendingRow(row.id, TransactionKind.loan);
    final loanId = loan.keys.single;
    final personId = (await _dao.getLoan(loanId))?.personId;
    if (personId == null) return null;
    final left = (await _dao.loanPostings(loanId: loanId)).fold(0, (sum, posting) => sum + posting.paise);
    return SplitShare(person: names[personId] ?? '', amountPaise: loan[loanId]!, paidBackPaise: loan[loanId]! - left);
  }

  /// The owner's share of a bill of [billPaise] once [shares] are taken off.
  /// Each friend is named once, with more than ₹0, and the owner keeps more
  /// than ₹0: a bill paid only for others is money lent.
  static int _ownShare(int billPaise, List<BillShare> shares) {
    final names = <String>{};
    for (final share in shares) {
      final name = share.person.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
      if (name.isEmpty) throw const LedgerException(LedgerFailure.invalidPerson);
      if (share.amountPaise <= 0 || !names.add(name)) throw const LedgerException(LedgerFailure.invalidSplit);
    }
    final own = billPaise - shares.fold<int>(0, (sum, share) => sum + share.amountPaise);
    if (own <= 0) throw const LedgerException(LedgerFailure.invalidSplit);
    return own;
  }

  /// A friend's share: lent from the account the bill was paid from, with
  /// the bill's method, day and shop.
  static LedgerEntry _shareEntry(
    String expenseId,
    String loanId,
    int paise,
    PaymentMethod method,
    String fundingAccountId,
    DateTime occurredAt,
    String? merchant,
    String? channel, [
    String? note,
  ]) => LedgerEntry(
    kind: TransactionKind.loan,
    method: method,
    channel: channel,
    occurredAt: occurredAt,
    merchant: merchant,
    note: note,
    splitOf: expenseId,
    postings: {loanId: paise, fundingAccountId: -paise},
  );
}
