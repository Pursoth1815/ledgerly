import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/capture.dart';

part 'capture_dao.g.dart';

/// Reads and writes the capture inbox's tables. Used only inside
/// `core/capture_inbox` (architecture rule 4).
@DriftAccessor(tables: [CaptureDrafts, TransactionSources, MerchantMemory, SplitPairs, IgnoredPatterns, TicketDrafts])
class CaptureDao extends DatabaseAccessor<AppDatabase> with _$CaptureDaoMixin {
  CaptureDao(super.attachedDatabase);

  /// Adds [draft] unless a message with the same identity is already kept.
  /// True when it was added.
  Future<bool> insertDraft(CaptureDraftsCompanion draft) async =>
      await into(captureDrafts).insert(draft, mode: InsertMode.insertOrIgnore) > 0;

  Future<CaptureDraft?> draftWithIdentity(String identity) =>
      (select(captureDrafts)..where((row) => row.identity.equals(identity))).getSingleOrNull();

  /// Removes a waiting item that nothing links to, such as a card bill
  /// adjustment whose extra has gone.
  Future<void> deletePendingDraft(String id) =>
      (delete(captureDrafts)..where((row) => row.id.equals(id) & row.status.equals('pending'))).go();

  Future<CaptureDraft?> getDraft(String id) =>
      (select(captureDrafts)..where((row) => row.id.equals(id))).getSingleOrNull();

  /// Whether a message with any of [identities] is kept, whatever became of
  /// it.
  Future<bool> hasIdentity(Set<String> identities) async =>
      await (select(captureDrafts)
            ..where((row) => row.identity.isIn(identities))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  /// Every sender a kept message came from.
  Future<Set<String>> senderCodes() async {
    final query = selectOnly(captureDrafts, distinct: true)
      ..addColumns([captureDrafts.senderCode])
      ..where(captureDrafts.senderCode.isNotNull());
    return {for (final row in await query.get()) row.read(captureDrafts.senderCode)!};
  }

  /// Whether this bill told by an app is kept already. Its text has only the
  /// bank, the digits and the amount, so the same three are the same text.
  Future<bool> hasAppBill(String channel, String? senderCode, String? last4, int amountPaise) async =>
      await (select(captureDrafts)
            ..where(
              (row) =>
                  row.channel.equals(channel) &
                  row.senderCode.equalsNullable(senderCode) &
                  row.last4.equalsNullable(last4) &
                  row.amountPaise.equals(amountPaise),
            )
            ..limit(1))
          .getSingleOrNull() !=
      null;

  /// Whether a payment with this bank reference and amount is already kept:
  /// the same payment told twice (proposal section 5, step 7).
  ///
  /// The two halves of a transfer or a card bill inside one bank share the
  /// sender, the reference and the amount, and are not a repeat: they differ
  /// in [kind], and the halves of a bill in [method].
  ///
  /// A pasted message may have no sender. With [acrossPasted], a payment
  /// with another sender counts too when it was pasted, or when this one
  /// [isPasted]. Use it only for a reference that is surely a bank's.
  Future<bool> hasReference(
    String? senderCode,
    String reference,
    int amountPaise, {
    required String kind,
    required String? method,
    required bool isPasted,
    required bool acrossPasted,
  }) async =>
      await (select(captureDrafts)
            ..where(
              (row) =>
                  (row.senderCode.equalsNullable(senderCode) |
                      (acrossPasted
                          ? (isPasted ? const Constant(true) : row.source.equals('paste'))
                          : const Constant(false))) &
                  row.reference.equals(reference) &
                  row.amountPaise.equals(amountPaise) &
                  row.kind.equals(kind) &
                  (kind == 'card_payment' ? row.method.equalsNullable(method) : const Constant(true)) &
                  row.status.equals('deleted').not(),
            )
            ..limit(1))
          .getSingleOrNull() !=
      null;

  SimpleSelectStatement<$CaptureDraftsTable, CaptureDraft> _pending() => select(captureDrafts)
    ..where((row) => row.status.equals('pending'))
    ..orderBy([(row) => OrderingTerm.desc(row.occurredAt), (row) => OrderingTerm.desc(row.receivedAt)]);

  /// The items waiting in the Review Inbox, newest first.
  Future<List<CaptureDraft>> pending() => _pending().get();

  /// Money that arrived and was dismissed on its own. It can still be the
  /// other half of a transfer or a card bill, until it is used for one.
  Future<List<CaptureDraft>> dismissedArrivals() =>
      (select(captureDrafts)..where(
            (row) =>
                row.status.equals('dismissed') &
                row.kind.isIn(const ['money_in', 'card_payment']) &
                row.settledWith.isNull(),
          ))
          .get();

  /// Money out closed as a sure self transfer since [since] (UTC
  /// milliseconds), newest first.
  Future<List<CaptureDraft>> ownTransfers(int since) =>
      (select(captureDrafts)
            ..where(
              (row) =>
                  row.status.equals('dismissed') &
                  row.ownTransferTo.isNotNull() &
                  row.updatedAt.isBiggerOrEqualValue(since),
            )
            ..orderBy([(row) => OrderingTerm.desc(row.occurredAt), (row) => OrderingTerm.desc(row.id)]))
          .get();

  /// The money that arrived for [outId], once it was closed with it.
  Future<CaptureDraft?> arrivalOf(String outId) =>
      (select(captureDrafts)
            ..where((row) => row.settledWith.equals(outId) & row.kind.equals('money_in'))
            ..limit(1))
          .getSingleOrNull();

  /// Card bills told from the card's side that the owner has answered: the
  /// card's "payment received", or the app that paid it.
  Future<List<CaptureDraft>> answeredCardBills() => (select(
    captureDrafts,
  )..where((row) => _isCardBill(row) & row.status.isIn(const ['dismissed', 'confirmed']))).get();

  /// Items of [kind] and [amountPaise] from [sources] that happened between
  /// [from] and [to] (UTC milliseconds), answered or not: the ones an SMS or
  /// an email of the same payment may repeat. The engine passes over the
  /// ones that are copies themselves.
  Future<List<CaptureDraft>> sameAmountAround({
    required String kind,
    required int amountPaise,
    required Set<String> sources,
    required int from,
    required int to,
  }) =>
      (select(captureDrafts)..where(
            (row) =>
                row.kind.equals(kind) &
                row.amountPaise.equals(amountPaise) &
                row.source.isIn(sources) &
                row.occurredAt.isBetweenValues(from, to),
          ))
          .get();

  /// Whether [id] has a copy of its own [kind] already: the SMS or email of
  /// the same payment. (Money that arrived points at a payment of another
  /// kind when it is the other half of a pair.)
  Future<bool> hasCopy(String id, String kind) async =>
      await (select(captureDrafts)
            ..where((row) => row.settledWith.equals(id) & row.kind.equals(kind))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  /// Card [accountId]'s own "payment received" messages, or the app that
  /// paid it, between [from] and [to] (UTC milliseconds, end excluded), as
  /// id and amount: waiting or dismissed, but not deleted or turned into an
  /// expense, and not closed as the copy of another such message (the
  /// card's and the app's, or an SMS and its email).
  Future<List<({String id, int paise, int at})>> cardBillPayments(
    String accountId, {
    required int from,
    required int to,
  }) async {
    final rows = await customSelect(
      'SELECT d.id AS id, d.amount_paise AS paise, d.occurred_at AS at FROM capture_drafts d '
      'LEFT JOIN capture_drafts f ON f.id = d.settled_with '
      "WHERE d.kind = 'card_payment' AND d.method = 'credit_card' AND d.account_id = ? "
      "AND d.status IN ('pending', 'dismissed') AND d.occurred_at >= ? AND d.occurred_at < ? "
      "AND NOT (f.id IS NOT NULL AND f.kind = 'card_payment' AND f.method = 'credit_card')",
      variables: [Variable.withString(accountId), Variable.withInt(from), Variable.withInt(to)],
      readsFrom: {captureDrafts},
    ).get();
    return [
      for (final row in rows) (id: row.read<String>('id'), paise: row.read<int>('paise'), at: row.read<int>('at')),
    ];
  }

  /// What was answered together with card bill [id], as its copy.
  Future<List<CaptureDraft>> copiesOf(String id) =>
      (select(captureDrafts)..where((row) => _isCardBill(row) & row.settledWith.equals(id))).get();

  static Expression<bool> _isCardBill($CaptureDraftsTable row) =>
      row.kind.equals('card_payment') & row.method.equals('credit_card');

  /// Emits once now and again after every change to what the Review Inbox
  /// shows: the items, the owner's answers, their name (in the settings), and
  /// the accounts an item may be about.
  ///
  /// The SQL must be this watcher's own: Drift shares one stream between
  /// equal SQL, whatever tables each reads from. With the ledger's SQL, this
  /// would only hear the ledger's changes.
  Stream<void> watchInboxChanges() => customSelect(
    "SELECT 'inbox'",
    readsFrom: {
      captureDrafts,
      splitPairs,
      ticketDrafts,
      attachedDatabase.shows,
      attachedDatabase.appSettings,
      attachedDatabase.accounts,
      // A payment saved another way may be one that waits ("Same payment?").
      attachedDatabase.ledgerTransactions,
      attachedDatabase.tasks,
    },
  ).watch().map((_) {});

  // --- Ticket SMS ----------------------------------------------------------

  /// Adds [ticket] unless a message with the same identity is kept. True
  /// when it was added.
  Future<bool> insertTicket(TicketDraftsCompanion ticket) async =>
      await into(ticketDrafts).insert(ticket, mode: InsertMode.insertOrIgnore) > 0;

  Future<bool> hasTicketIdentity(String identity) async =>
      await (select(ticketDrafts)
            ..where((row) => row.identity.equals(identity))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  Future<TicketDraftRow?> getTicket(String id) =>
      (select(ticketDrafts)..where((row) => row.id.equals(id))).getSingleOrNull();

  /// The tickets waiting in the Review Inbox, newest first.
  Future<List<TicketDraftRow>> pendingTickets() =>
      (select(ticketDrafts)
            ..where((row) => row.status.equals('pending'))
            ..orderBy([(row) => OrderingTerm.desc(row.receivedAt), (row) => OrderingTerm.desc(row.id)]))
          .get();

  /// The waiting [kind] ticket with PNR [reference], newest first; null
  /// when there is none.
  Future<TicketDraftRow?> pendingTicketWithReference(String kind, String reference) =>
      (select(ticketDrafts)
            ..where((row) => row.status.equals('pending') & row.kind.equals(kind) & row.reference.equals(reference))
            ..orderBy([(row) => OrderingTerm.desc(row.receivedAt)])
            ..limit(1))
          .getSingleOrNull();

  /// The sender codes of every ticket SMS kept, so a pasted copy of one is
  /// known.
  Future<Set<String>> ticketSenderCodes() async {
    final query = selectOnly(ticketDrafts, distinct: true)
      ..addColumns([ticketDrafts.senderCode])
      ..where(ticketDrafts.senderCode.isNotNull());
    return {for (final row in await query.get()) row.read(ticketDrafts.senderCode)!};
  }

  Future<int> updateTicket(String id, TicketDraftsCompanion change) =>
      (update(ticketDrafts)..where((row) => row.id.equals(id))).write(change);

  Future<Set<(String, String)>> allSplitPairs() async => {
    for (final row in await select(splitPairs).get()) (row.outId, row.intoId),
  };

  Future<void> addSplitPair(String outId, String intoId, int now) =>
      into(splitPairs).insertOnConflictUpdate(SplitPairsCompanion.insert(outId: outId, intoId: intoId, createdAt: now));

  Future<void> removeSplitPair(String outId, String intoId) =>
      (delete(splitPairs)..where((row) => row.outId.equals(outId) & row.intoId.equals(intoId))).go();

  Future<bool> isIgnored(String pattern) async =>
      await (select(ignoredPatterns)..where((row) => row.pattern.equals(pattern))).getSingleOrNull() != null;

  Future<void> addIgnored(String pattern, int now) =>
      into(ignoredPatterns).insert(IgnoredPatternsCompanion.insert(pattern: pattern, createdAt: now));

  Future<void> removeIgnored(String pattern) =>
      (delete(ignoredPatterns)..where((row) => row.pattern.equals(pattern))).go();

  Future<void> updateDraft(String id, CaptureDraftsCompanion changes) =>
      (update(captureDrafts)..where((row) => row.id.equals(id))).write(changes);

  /// Whether any detected item is already linked to [transactionId].
  Future<bool> hasSource(String transactionId) async =>
      await (select(transactionSources)
            ..where((row) => row.transactionId.equals(transactionId))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  Future<void> addSource(String draftId, String transactionId, String role, int now) => into(transactionSources).insert(
    TransactionSourcesCompanion.insert(draftId: draftId, transactionId: transactionId, role: role, createdAt: now),
  );

  /// The detected items [transactionId] came from, or that are its evidence.
  Future<List<CaptureDraft>> draftsOf(String transactionId) async {
    final query = select(captureDrafts)
        .join([innerJoin(transactionSources, transactionSources.draftId.equalsExp(captureDrafts.id))]);
    query.where(transactionSources.transactionId.equals(transactionId));
    return [for (final row in await query.get()) row.readTable(captureDrafts)];
  }

  /// What was detected after [since] and still waits. A first import and
  /// what the owner pasted are left out: they are never announced.
  Future<List<CaptureDraft>> detectedAfter(int since) =>
      (_pending()..where(
            (row) =>
                row.createdAt.isBiggerThanValue(since) & row.batch.isNull() & row.source.isIn(const ['sms', 'bill']),
          ))
          .get();

  Future<void> removeSource(String draftId) =>
      (delete(transactionSources)..where((row) => row.draftId.equals(draftId))).go();

  /// What the last saved payment to [payee] was saved as, newest first.
  Future<String?> lastConfirmedTransaction(String payee) async =>
      (await (select(captureDrafts)
                ..where((row) => row.payee.equals(payee) & row.status.equals('confirmed'))
                ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)])
                ..limit(1))
              .getSingleOrNull())
          ?.transactionId;

  Future<String?> rememberedCategory(String merchantKey) async => (await (select(
    merchantMemory,
  )..where((row) => row.merchantKey.equals(merchantKey))).getSingleOrNull())?.categoryId;

  /// Every shop with the category last chosen for it.
  Future<Map<String, String>> rememberedShops() async => {
    for (final row in await select(merchantMemory).get()) row.merchantKey: row.categoryId,
  };

  Future<void> remember(String merchantKey, String categoryId, int now) => into(merchantMemory).insertOnConflictUpdate(
    MerchantMemoryCompanion.insert(merchantKey: merchantKey, categoryId: categoryId, updatedAt: now),
  );
}
