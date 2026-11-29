import 'dart:math';

import 'package:drift/drift.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sms_parser/sms_parser.dart';

import '../database/app_database.dart';
import '../ledger/banks.dart';
import '../ledger/ledger_defaults.dart';
import '../ledger/ledger_engine.dart';
import '../ledger/ledger_types.dart';
import 'capture_dao.dart';
import 'capture_types.dart';

part 'capture_inbox_engine.g.dart';

final _log = Logger('core.capture_inbox');

/// The capture inbox (ADR 0007, proposal section 5): every detected payment
/// waits here as an item until the owner confirms, corrects, dismisses or
/// deletes it. Nothing detected becomes money on its own.
///
/// Confirming is one database transaction: the expense, under the id the
/// item was given when it was detected, its source link, and the new status.
/// The message text is removed once an item is confirmed or dismissed
/// (owner, 21 Nov 2026); only the details read from it stay.
class CaptureInboxEngine {
  CaptureInboxEngine(this._db, this._ledger, {DateTime Function()? clock, Random? random})
    : _dao = CaptureDao(_db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final AppDatabase _db;
  final LedgerEngine _ledger;
  final CaptureDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  // --- Reading messages ---------------------------------------------------

  /// Reads [messages] and adds each new payment to the Review Inbox. A
  /// message already kept, or one that is not a transaction, is skipped. A
  /// payment already typed in by hand gets the message as evidence instead of
  /// a second item (proposal section 5, step 7).
  Future<IngestReport> ingest(Iterable<IncomingSms> messages, {String? batch}) async {
    var report = const IngestReport();
    final accounts = [...await _ledger.accounts(AccountKind.bank), ...await _ledger.accounts(AccountKind.creditCard)];
    for (final message in messages) {
      report += await _ingestOne(message, accounts, batch);
    }
    if (report.added > 0 || report.matched > 0) {
      _log.info('ingested read=${report.read} added=${report.added} matched=${report.matched}');
    }
    return report;
  }

  Future<IngestReport> _ingestOne(IncomingSms message, List<LedgerAccount> accounts, String? batch) async {
    const skipped = IngestReport(read: 1, skipped: 1);
    final parsed = parseSms(address: message.address, body: message.body, receivedAt: message.receivedAt);
    if (parsed == null) return skipped;
    final identity = smsIdentity(parsed.senderCode, message.body);
    if (await _dao.hasIdentity(identity)) return skipped;
    final reference = parsed.reference;
    if (reference != null && await _dao.hasReference(parsed.senderCode, reference, parsed.amountPaise)) {
      return skipped;
    }

    final kind = switch (parsed.kind) {
      SmsKind.spend => InboxKind.spend,
      SmsKind.moneyIn => InboxKind.moneyIn,
      SmsKind.atm => InboxKind.atm,
      SmsKind.cardPayment => InboxKind.cardPayment,
    };
    final account = _match(parsed.senderCode, parsed.last4, parsed.method, accounts);
    final method = _methodOf(parsed, account);
    final merchantKey = _merchantKey(parsed.payee);
    final categoryId = merchantKey == null ? null : await _dao.rememberedCategory(merchantKey);
    final id = _newId();
    final now = _now;

    return _db.transaction(() async {
      var status = 'pending';
      String? evidenceFor;
      if (kind == InboxKind.spend && account != null) {
        // Typed in by hand already: attach the message, do not add it again.
        for (final candidate in await _ledger.expensesLike(
          amountPaise: parsed.amountPaise,
          fundingAccountId: account.id,
          around: parsed.occurredAt,
        )) {
          if (!await _dao.hasSource(candidate)) {
            evidenceFor = candidate;
            status = 'linked';
            break;
          }
        }
      }
      final added = await _dao.insertDraft(
        CaptureDraftsCompanion.insert(
          id: id,
          identity: identity,
          source: 'sms',
          senderCode: Value(parsed.senderCode),
          // Evidence needs only the details, not the text.
          body: Value(status == 'pending' ? message.body : null),
          receivedAt: message.receivedAt.toUtc().millisecondsSinceEpoch,
          occurredAt: parsed.occurredAt.toUtc().millisecondsSinceEpoch,
          kind: kind.db,
          amountPaise: parsed.amountPaise,
          method: Value(method?.db),
          channel: Value(parsed.method == SmsMethod.card ? parsed.channel : null),
          last4: Value(parsed.last4),
          payee: Value(parsed.payee),
          toPerson: Value(parsed.toPerson),
          reference: Value(reference),
          accountId: Value(account?.id),
          categoryId: Value(categoryId),
          status: status,
          transactionId: evidenceFor ?? _newId(),
          batch: Value(batch),
          createdAt: now,
          updatedAt: now,
        ),
      );
      if (!added) return skipped;
      if (evidenceFor != null) {
        await _dao.addSource(id, evidenceFor, 'evidence', now);
        return const IngestReport(read: 1, matched: 1);
      }
      return const IngestReport(read: 1, added: 1);
    });
  }

  /// The saved account or card the message is about: the same bank by its
  /// sender code, and the same last four digits. With no digits, the bank's
  /// only account (or card) of that kind.
  static LedgerAccount? _match(String? senderCode, String? last4, SmsMethod by, List<LedgerAccount> accounts) {
    if (senderCode == null) return null;
    final code = bankCodeOfSender(senderCode);
    final kinds = switch (by) {
      SmsMethod.card => {AccountKind.creditCard},
      SmsMethod.upi => {AccountKind.bank},
      SmsMethod.unknown => {AccountKind.bank, AccountKind.creditCard},
    };
    final sameBank = [
      for (final account in accounts)
        if (account.bankCode == code && kinds.contains(account.kind)) account,
    ];
    if (last4 != null) {
      final exact = sameBank.where((a) => a.last4 == last4).toList();
      return exact.length == 1 ? exact.single : null;
    }
    // No digits: only a bank whose kind is known and has exactly one.
    if (by == SmsMethod.unknown) return null;
    return sameBank.length == 1 ? sameBank.single : null;
  }

  /// Matches the waiting items again, after an account or card was added,
  /// changed or removed (owner, 29 Nov 2026): a payment read before its card
  /// was saved gets the card, and the method when the message did not say.
  /// It also takes a shop's remembered category when it has none. Returns
  /// how many changed.
  Future<int> rematch() => _db.transaction(() async {
    final accounts = [...await _ledger.accounts(AccountKind.bank), ...await _ledger.accounts(AccountKind.creditCard)];
    var changed = 0;
    for (final row in await _dao.pending()) {
      final by = switch (row.method) {
        null => SmsMethod.unknown,
        'credit_card' => SmsMethod.card,
        _ => SmsMethod.upi,
      };
      final account = _match(row.senderCode, row.last4, by, accounts);
      final method =
          row.method ??
          switch (account?.kind) {
            AccountKind.creditCard => PaymentMethod.creditCard.db,
            AccountKind.bank => PaymentMethod.upi.db,
            _ => null,
          };
      final key = _merchantKey(row.payee);
      final category = row.categoryId ?? (key == null ? null : await _dao.rememberedCategory(key));
      if (account?.id == row.accountId && method == row.method && category == row.categoryId) continue;
      await _dao.updateDraft(
        row.id,
        CaptureDraftsCompanion(
          accountId: Value(account?.id),
          method: Value(method),
          categoryId: Value(category),
          updatedAt: Value(_now),
        ),
      );
      changed++;
    }
    if (changed > 0) _log.info('rematched changed=$changed');
    return changed;
  });

  /// The payment method to save: a card is Credit Card; a bank account is
  /// UPI, or the bank-only method the message names. Unknown until the
  /// message or its account says.
  static PaymentMethod? _methodOf(ParsedSms parsed, LedgerAccount? account) {
    final method = switch (parsed.method) {
      SmsMethod.card => SmsMethod.card,
      SmsMethod.upi => SmsMethod.upi,
      SmsMethod.unknown => switch (account?.kind) {
        AccountKind.creditCard => SmsMethod.card,
        AccountKind.bank => SmsMethod.upi,
        _ => SmsMethod.unknown,
      },
    };
    return switch (method) {
      SmsMethod.card => PaymentMethod.creditCard,
      SmsMethod.upi => switch (parsed.channel) {
        'debit_card' => PaymentMethod.debitCard,
        'auto_debit' => PaymentMethod.autoDebit,
        'net_banking' => PaymentMethod.netBanking,
        _ => PaymentMethod.upi,
      },
      SmsMethod.unknown => null,
    };
  }

  static String? _merchantKey(String? payee) {
    final key = payee?.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    return key == null || key.isEmpty ? null : key;
  }

  // --- The Review Inbox ---------------------------------------------------

  /// The items waiting for the owner, newest first, as they change.
  Stream<List<InboxItem>> watchPending() => _dao.watchPending().map((rows) => [for (final row in rows) _item(row)]);

  /// The items waiting, read once.
  Future<List<InboxItem>> pending() async => [for (final row in await _dao.pending()) _item(row)];

  /// What one import found, for its summary (mockup `SmsSetup.dc.html`,
  /// S4b): only the items still waiting.
  Future<List<InboxItem>> pendingInBatch(String batch) async => [
    for (final row in await _dao.draftsInBatch(batch))
      if (row.status == 'pending') _item(row),
  ];

  Future<InboxItem?> getItem(String id) async {
    final row = await _dao.getDraft(id);
    return row == null ? null : _item(row);
  }

  /// Looks Good: saves the item as an expense, as detected or with the
  /// owner's corrections in [expense]. Returns the expense's id.
  Future<String> confirm(String id, {InboxExpense? expense}) => _db.transaction(() async {
    final row = await _pending(id);
    final item = _item(row);
    if (expense == null && item.kind != InboxKind.spend) throw const InboxException(InboxFailure.notSpending);
    final details = expense ?? _asDetected(item);
    await _ledger.recordExpense(
      id: row.transactionId,
      amountPaise: details.amountPaise,
      method: details.method,
      fundingAccountId: details.fundingAccountId,
      categoryId: details.categoryId,
      occurredAt: details.occurredAt,
      merchant: details.merchant,
      note: details.note,
      channel: details.channel,
    );
    final now = _now;
    await _dao.addSource(id, row.transactionId, 'primary', now);
    await _dao.updateDraft(
      id,
      CaptureDraftsCompanion(status: const Value('confirmed'), body: const Value(null), updatedAt: Value(now)),
    );
    // The next payment at this shop comes with the same category.
    final key = _merchantKey(details.merchant ?? item.payee);
    if (key != null) await _dao.remember(key, details.categoryId, now);
    return row.transactionId;
  });

  /// Looks Good on several ready items at once, such as one bank's or one
  /// shop's after an import (owner, 29 Nov 2026). With a [categoryId] they
  /// are all saved in it, and the shop remembers it. All are saved, or none.
  /// Returns the items saved, for one Undo.
  Future<List<String>> confirmAll(Iterable<String> ids, {String? categoryId}) => _db.transaction(() async {
    final saved = <String>[];
    for (final id in ids) {
      if (categoryId == null) {
        await confirm(id);
      } else {
        final detected = _asDetected(_item(await _pending(id)));
        await confirm(
          id,
          expense: InboxExpense(
            amountPaise: detected.amountPaise,
            method: detected.method,
            fundingAccountId: detected.fundingAccountId,
            categoryId: categoryId,
            occurredAt: detected.occurredAt,
            merchant: detected.merchant,
            channel: detected.channel,
          ),
        );
      }
      saved.add(id);
    }
    return saved;
  });

  /// Undo after Looks Good all: every one of them waits again.
  Future<void> undoConfirmAll(Iterable<String> ids) => _db.transaction(() async {
    for (final id in ids) {
      await undoConfirm(id);
    }
  });

  /// The details Looks Good saves without a correction.
  InboxExpense _asDetected(InboxItem item) {
    final method = item.method;
    final account = item.accountId;
    if (method == null || account == null || item.toPerson) throw const InboxException(InboxFailure.incomplete);
    return InboxExpense(
      amountPaise: item.amountPaise,
      method: method,
      fundingAccountId: account,
      categoryId: item.categoryId ?? miscCategoryId,
      occurredAt: item.occurredAt,
      merchant: item.payee,
      channel: item.channel,
    );
  }

  /// Undo after Looks Good: the expense is removed and the item waits again,
  /// with a new id for its next confirmation.
  Future<void> undoConfirm(String id) => _db.transaction(() async {
    final row = await _dao.getDraft(id) ?? (throw const InboxException(InboxFailure.notFound));
    if (row.status != 'confirmed') throw const InboxException(InboxFailure.alreadyHandled);
    await _ledger.delete(row.transactionId);
    await _dao.removeSource(id);
    await _dao.updateDraft(
      id,
      CaptureDraftsCompanion(status: const Value('pending'), transactionId: Value(_newId()), updatedAt: Value(_now)),
    );
  });

  /// Dismiss: not spending, or not wanted. The text is removed; Undo brings
  /// the item back with its details.
  Future<void> dismiss(String id) => _close(id, 'dismissed');

  /// Delete from the inbox (the red bin); Undo brings it back.
  Future<void> deleteItem(String id) => _close(id, 'deleted');

  Future<void> _close(String id, String status) => _db.transaction(() async {
    await _pending(id);
    await _dao.updateDraft(
      id,
      CaptureDraftsCompanion(status: Value(status), body: const Value(null), updatedAt: Value(_now)),
    );
  });

  /// Undo after Dismiss or Delete.
  Future<void> restore(String id) => _db.transaction(() async {
    final row = await _dao.getDraft(id) ?? (throw const InboxException(InboxFailure.notFound));
    if (row.status != 'dismissed' && row.status != 'deleted') throw const InboxException(InboxFailure.alreadyHandled);
    await _dao.updateDraft(id, CaptureDraftsCompanion(status: const Value('pending'), updatedAt: Value(_now)));
  });

  Future<CaptureDraft> _pending(String id) async {
    final row = await _dao.getDraft(id) ?? (throw const InboxException(InboxFailure.notFound));
    if (row.status != 'pending') throw const InboxException(InboxFailure.alreadyHandled);
    return row;
  }

  static InboxItem _item(CaptureDraft row) => InboxItem(
    id: row.id,
    kind: InboxKind.fromDb(row.kind),
    amountPaise: row.amountPaise,
    occurredAt: DateTime.fromMillisecondsSinceEpoch(row.occurredAt),
    receivedAt: DateTime.fromMillisecondsSinceEpoch(row.receivedAt),
    transactionId: row.transactionId,
    senderCode: row.senderCode,
    method: row.method == null ? null : PaymentMethod.fromDb(row.method!),
    channel: row.channel,
    last4: row.last4,
    payee: row.payee,
    toPerson: row.toPerson,
    accountId: row.accountId,
    categoryId: row.categoryId,
    batch: row.batch,
    body: row.body,
  );
}

/// The capture inbox, shared by the Review Inbox, Today and the SMS scan.
@Riverpod(keepAlive: true)
CaptureInboxEngine captureInboxEngine(Ref ref) =>
    CaptureInboxEngine(ref.watch(appDatabaseProvider), ref.watch(ledgerEngineProvider));

/// The items waiting in the Review Inbox, as they change.
@riverpod
Stream<List<InboxItem>> pendingInboxItems(Ref ref) => ref.watch(captureInboxEngineProvider).watchPending();
