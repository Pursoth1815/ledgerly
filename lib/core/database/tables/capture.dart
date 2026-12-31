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

  /// sms or paste (Phase 3, round 15), email: a bank alert email (Phase 6),
  /// or bill: a card bill paid more than its expenses, worked out by Loopd
  /// (B5, Phase 6, part 5).
  TextColumn get source => text().check(source.isIn(const ['sms', 'paste', 'email', 'bill']))();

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
  /// For the SMS and the email of one payment: the one that came first
  /// (Phase 6).
  TextColumn get settledWith => text().nullable()();

  /// When the owner said "I lent it"; null when they have not. A lent item
  /// stays pending until it is added to Lending, and is never spending. It
  /// keeps this once added, so Undo puts it back under Lent.
  IntColumn get lentAt => integer().nullable()();

  /// For money out Loopd closed by itself, as a self transfer there is no
  /// doubt about (owner, 31 Dec 2026): the account it went to. Null for
  /// everything the owner answered.
  TextColumn get ownTransferTo => text().nullable()();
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

/// A train or bus ticket read from an SMS (proposal section 7, mockups T4 and
/// T5). It waits in the Review Inbox's Tickets section until it is saved as
/// a ticket or deleted; nothing is saved to Tickets before that. The message
/// text is not kept: only what was read from it.
///
/// A bus's journey-day message whose reference matches a saved ticket is
/// added to that ticket at once (owner, 3 Dec 2026); its row is kept as
/// `added`, so the same message is never read twice.
@DataClassName('TicketDraftRow')
class TicketDrafts extends Table {
  TextColumn get id => text()();

  /// The SMS identity (sender code and text), as for payments.
  TextColumn get identity => text().unique()();

  /// sms or paste.
  TextColumn get source => text().check(source.isIn(const ['sms', 'paste']))();
  TextColumn get senderCode => text().nullable()();
  IntColumn get receivedAt => integer()();

  /// train, or bus for the bus operator's journey-day message.
  TextColumn get kind => text().check(kind.isIn(const ['train', 'bus']))();

  /// The PNR or the bus ticket's reference.
  TextColumn get reference => text()();

  /// The day it leaves, yyyy-mm-dd, and when, in minutes after midnight.
  TextColumn get travelDate => text().nullable()();
  IntColumn get departMinute => integer().nullable().check(departMinute.isBetweenValues(0, 1439))();
  TextColumn get trainNumber => text().nullable()();
  TextColumn get fromPlace => text().nullable()();
  TextColumn get toPlace => text().nullable()();
  TextColumn get travelClass => text().nullable()();

  /// The first passenger's coach, seat and berth, or their status, such as
  /// WL 9. A bus has only a seat. The SMS gives a train's seat number, never
  /// its berth (owner, 19 Dec 2026).
  TextColumn get coach => text().nullable()();
  TextColumn get seat => text().nullable()();
  TextColumn get berth => text().nullable()();
  TextColumn get seatStatus => text().nullable()();
  TextColumn get boardingFrom => text().nullable()();
  BoolColumn get chartPrepared => boolean().nullable()();

  /// A bus's number plate, the conductor's phone, its route and platform.
  TextColumn get vehicle => text().nullable()();
  TextColumn get conductorPhone => text().nullable()();
  TextColumn get busRoute => text().nullable()();
  TextColumn get platform => text().nullable()();

  /// pending (in the Review Inbox), saved, deleted, or added (to a saved
  /// ticket, without review).
  TextColumn get status => text().check(status.isIn(const ['pending', 'saved', 'deleted', 'added']))();

  /// The ticket it was saved as or added to; for a pending one, the saved
  /// ticket with the same PNR, which Review changes instead of adding a new
  /// one.
  TextColumn get tripId => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
