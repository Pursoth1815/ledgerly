// Drift's column CHECK constraints name the column inside its own getter
// (`amountPaise.equals(0).not()`), which this lint misreads as recursion.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// The double-entry ledger (ADR 0006, proposal section 13), owned by
// `core/ledger`. Amounts are whole paise. Times are UTC milliseconds.

/// Every place money can be: bank accounts, cards, Cash in hand, and the
/// bookkeeping accounts behind categories, income, adjustments and openings.
class Accounts extends Table {
  TextColumn get id => text()();

  /// bank, credit_card, cash, category, income, loan, adjustment, write_off,
  /// opening.
  TextColumn get kind => text().check(
    kind.isIn(const [
      'bank',
      'credit_card',
      'cash',
      'category',
      'income',
      'loan',
      'adjustment',
      'write_off',
      'opening',
      'debt',
    ]),
  )();

  /// The nickname, such as Primary or Kiwi; the plain name for built-in
  /// accounts and categories.
  TextColumn get name => text()();

  /// The bank as chosen from the list or typed, such as Federal Bank (banks
  /// and cards). Kept as text because two list entries can share one sender
  /// code, and a bank typed by hand has none.
  TextColumn get bankName => text().nullable()();

  /// The six-letter SMS sender code, such as FEDBNK (banks and cards).
  TextColumn get bankCode => text().nullable()();

  /// Last four digits of the account or card number. A bank account can have
  /// only its last three (owner, 1 Dec 2026).
  TextColumn get last4 => text().nullable()();

  /// The day of the month a credit card's bill is due, 1 to 31; a shorter
  /// month uses its last day (owner, 23 Nov 2026). Null when not set.
  IntColumn get billDueDay => integer().nullable().check(billDueDay.isBetweenValues(1, 31))();

  /// How many days after the billing date a credit card's bill must be
  /// paid by, 1 to 27, as the bank's statement says (owner, 13 Dec 2026).
  /// Null when not set: the bill is due on its billing date.
  IntColumn get billPayDays => integer().nullable().check(billPayDays.isBetweenValues(1, 27))();

  /// The address the bank sends its alert emails to, in lower case (banks
  /// and cards; Phase 6, owner, 8 Dec 2026). Optional. Only bank emails sent
  /// to a saved address are read.
  TextColumn get alertEmail => text().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  /// Used for family: new payments from it start as "Not my spending"
  /// (owner, 29 Dec 2026).
  BoolColumn get forFamily => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  /// Removed accounts keep their past transactions (no archived state).
  IntColumn get removedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// The owner's own UPI IDs, each under one of their bank accounts (owner,
/// 31 Dec 2026): for their QR to be paid with, and to know money sent to
/// one of them is their own. Never logged.
@DataClassName('UpiIdRow')
class OwnUpiIds extends Table {
  /// In lower case, such as asha@okexample. One ID pays into one account.
  TextColumn get upiId => text()();
  TextColumn get accountId => text().references(Accounts, #id)();

  /// When its QR was last shown, in UTC milliseconds: the newest shows first
  /// next time.
  IntColumn get shownAt => integer()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {upiId};
}

/// The look of a category account: a colour and an icon. No two categories
/// share either (owner, 18 Nov 2026), so there are at most twenty-five.
class Categories extends Table {
  TextColumn get accountId => text().references(Accounts, #id)();

  /// Index into the category palette (0 to 24).
  IntColumn get colour => integer().check(colour.isBetweenValues(0, 24))();

  /// Icon key, such as food or bus.
  TextColumn get icon => text()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column<Object>> get primaryKey => {accountId};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {colour},
    {icon},
  ];

  @override
  bool get isStrict => true;
}

/// One money event. Its postings (at least two) always sum to zero.
///
/// The two indexes find a purchase's refunds and a bill's split shares:
/// every spending total looks for both, for each purchase it reads.
@TableIndex.sql('''
  CREATE INDEX ledger_transactions_refund_of ON ledger_transactions (refund_of)
  WHERE refund_of IS NOT NULL
''')
@TableIndex.sql('''
  CREATE INDEX ledger_transactions_split_of ON ledger_transactions (split_of)
  WHERE split_of IS NOT NULL
''')
@DataClassName('LedgerTransaction')
class LedgerTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text().check(
    kind.isIn(const [
      'expense',
      'refund',
      'income',
      'transfer',
      'card_payment',
      'loan',
      'repayment',
      'write_off',
      'adjustment',
      'opening_balance',
      'borrow',
      'pay_back',
    ]),
  )();

  /// Required for expenses, refunds, loans and repayments; empty otherwise.
  TextColumn get paymentMethod => text().nullable().check(
    paymentMethod.isIn(const ['upi', 'credit_card', 'cash', 'debit_card', 'net_banking', 'auto_debit']),
  )();

  /// How the SMS says it happened, such as upi_qr for a card paid by UPI QR.
  TextColumn get channel => text().nullable()();
  IntColumn get occurredAt => integer()();

  /// The local calendar day, YYYY-MM-DD, for totals by day.
  TextColumn get localDate => text()();

  /// The shop or person. For a loan: what it was for.
  TextColumn get merchant => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get refundOf => text().nullable().references(LedgerTransactions, #id)();

  /// For a loan: the expense whose bill it is a friend's share of (Phase 11,
  /// part 4). The expense is the owner's share; it and its loans are one
  /// split, paid from the same account.
  TextColumn get splitOf => text().nullable().references(LedgerTransactions, #id)();

  /// An expense paid for someone else, such as family (owner, 29 Dec 2026):
  /// it counts in its card's bill and in no spending total.
  BoolColumn get notMine => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// Someone money was lent to (proposal section 6). Only a name is kept.
@DataClassName('Person')
class People extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// Who each loan account belongs to. The amount, the day, and what it was
/// for are in its transaction, so Undo covers them all.
class Loans extends Table {
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get personId => text().references(People, #id)();

  @override
  Set<Column<Object>> get primaryKey => {accountId};

  @override
  bool get isStrict => true;
}

/// How much moved into (+) or out of (−) one account in one transaction.
class Postings extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId => text().references(LedgerTransactions, #id)();
  TextColumn get accountId => text().references(Accounts, #id)();
  IntColumn get amountPaise => integer().check(amountPaise.equals(0).not())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {transactionId, accountId},
  ];

  @override
  bool get isStrict => true;
}

/// A full snapshot after every create, edit, delete, restore and undo.
class TransactionRevisions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get transactionId => text().references(LedgerTransactions, #id)();
  IntColumn get revision => integer()();

  /// create, edit, delete or undo.
  TextColumn get action => text()();
  TextColumn get snapshotJson => text()();
  TextColumn get reason => text().nullable()();

  /// Groups the revisions written by one user action.
  TextColumn get operationId => text().nullable()();
  IntColumn get changedAt => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {transactionId, revision},
  ];

  @override
  bool get isStrict => true;
}

/// A balance you checked in your bank or card app, in the ledger's sign.
class BalanceCheckpoints extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  IntColumn get asOf => integer()();
  IntColumn get actualPaise => integer()();

  /// manual for now; later sources arrive with their phases.
  TextColumn get source => text()();
  TextColumn get note => text().nullable()();

  /// Set when something dated before this check is edited.
  BoolColumn get needsRecheck => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
