// Drift's column CHECK constraints name the column inside its own getter,
// which this lint misreads as recursion.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// The capture inbox (ADR 0007, proposal section 5), owned by
// `core/capture_inbox`. Amounts are whole paise. Times are UTC milliseconds.

/// One detected item waiting in the Review Inbox, or already dealt with.
/// Nothing here is money until it is confirmed: confirming writes the
/// ledger entry, the source link and the new status in one transaction.
class CaptureDrafts extends Table {
  TextColumn get id => text()();

  /// The SMS identity (sender code and text), so a message read twice, by
  /// the receiver and a scan or after a reinstall, is kept once.
  TextColumn get identity => text().unique()();

  /// sms or paste (Phase 3, round 15).
  TextColumn get source => text().check(source.isIn(const ['sms', 'paste']))();

  /// The six-letter sender code, such as FEDBNK.
  TextColumn get senderCode => text().nullable()();

  /// The message itself, kept only while it waits; it is removed once the
  /// item is confirmed or dismissed (owner, 21 Nov 2026).
  TextColumn get body => text().nullable()();
  IntColumn get receivedAt => integer()();

  /// When it happened, as the message says.
  IntColumn get occurredAt => integer()();

  /// spend, money_in, atm or card_payment. Only spend can become an expense.
  TextColumn get kind => text().check(kind.isIn(const ['spend', 'money_in', 'atm', 'card_payment']))();
  IntColumn get amountPaise => integer().check(amountPaise.isBiggerThanValue(0))();

  /// A payment method's stored name (upi, credit_card, debit_card, …); null
  /// when the message does not say how it was paid.
  TextColumn get method => text().nullable()();

  /// upi_qr for a card paid by UPI QR; bill_app for a card bill told by the
  /// app that paid it, which is never copied to an expense.
  TextColumn get channel => text().nullable()();

  /// The last digits the message shows: four, or only two or three. The
  /// missing ones are never filled in (owner, 1 Dec 2026).
  TextColumn get last4 => text().nullable()();

  /// The shop or person, as the message writes it.
  TextColumn get payee => text().nullable()();
  BoolColumn get toPerson => boolean().withDefault(const Constant(false))();
  TextColumn get reference => text().nullable()();

  /// The bank account or card the message was matched to; null when none of
  /// the saved ones fits.
  TextColumn get accountId => text().nullable()();

  /// The category remembered for this shop, if any.
  TextColumn get categoryId => text().nullable()();

  /// pending (in the Review Inbox), confirmed, dismissed, deleted, or linked
  /// (attached as evidence to what was typed in by hand).
  TextColumn get status =>
      text().check(status.isIn(const ['pending', 'confirmed', 'dismissed', 'deleted', 'linked']))();

  /// The id the transaction gets when this is confirmed (ADR 0007).
  TextColumn get transactionId => text()();

  /// The first-run import it came from, if any.
  TextColumn get batch => text().nullable()();

  /// For money that arrived: the money-out item it was dismissed with. It is
  /// used for one transfer or card bill only, never for a later payment of
  /// the same amount. For a second message about one card bill: the first.
  TextColumn get settledWith => text().nullable()();

  /// When the owner said "I lent it"; null when they have not. A lent item
  /// stays pending until it is added to Lending, and is never spending. It
  /// keeps this once added, so Undo puts it back under Lent.
  IntColumn get lentAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// Which detected items a transaction came from (ADR 0007): one primary, or
/// the two halves of a pair, plus any evidence.
@TableIndex.sql('''
  CREATE UNIQUE INDEX transaction_sources_one_role
    ON transaction_sources (transaction_id, role)
    WHERE role IN ('primary', 'pair_debit', 'pair_credit')
''')
class TransactionSources extends Table {
  TextColumn get draftId => text().references(CaptureDrafts, #id)();
  TextColumn get transactionId => text()();
  TextColumn get role => text().check(role.isIn(const ['primary', 'pair_debit', 'pair_credit', 'evidence']))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {draftId};

  @override
  bool get isStrict => true;
}

/// What the owner answered about a possible self transfer or card bill. The
/// same id twice means "It's a payment": that item is never asked about
/// again. Two ids mean those two messages are not a pair.
class SplitPairs extends Table {
  @ReferenceName('splitAsOut')
  TextColumn get outId => text().references(CaptureDrafts, #id)();

  @ReferenceName('splitAsInto')
  TextColumn get intoId => text().references(CaptureDrafts, #id)();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {outId, intoId};

  @override
  bool get isStrict => true;
}

/// Messages to skip from now on ("Not a payment · ignore messages like
/// this", screen S10). Only a hash of the sender and the pattern is kept,
/// never the words.
class IgnoredPatterns extends Table {
  TextColumn get pattern => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {pattern};

  @override
  bool get isStrict => true;
}

/// The category last chosen for a shop, so its next payment comes with it
/// (proposal section 5, merchant memory).
class MerchantMemory extends Table {
  /// The shop's name in lower case with spaces tidied.
  TextColumn get merchantKey => text()();
  TextColumn get categoryId => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {merchantKey};

  @override
  bool get isStrict => true;
}
