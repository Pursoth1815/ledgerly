import 'dart:math';

import 'package:drift/drift.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sms_parser/sms_parser.dart';

import '../database/app_database.dart';
import '../ledger/account_digits.dart';
import '../ledger/banks.dart';
import '../ledger/ledger_defaults.dart';
import '../ledger/ledger_engine.dart';
import '../ledger/ledger_types.dart';
import '../ledger/upi_ids.dart';
import '../planner/tasks_engine.dart';
import '../settings/profile_name_setting.dart';
import '../shows/shows_engine.dart';
import 'bill_copies.dart';
import 'capture_dao.dart';
import 'capture_types.dart';
import 'own_name.dart';
import 'pairing.dart';
import 'repayment_matches.dart';
import 'ticket_inbox.dart' show ticketDraftOf;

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
      _tasks = TasksEngine(_db, clock: clock),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final AppDatabase _db;
  final LedgerEngine _ledger;
  final CaptureDao _dao;

  /// To read which expenses paid an Agenda payment, and to note the debits a
  /// bank says are still to come.
  final TasksEngine _tasks;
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
    final accounts = await _accounts();
    for (final message in messages) {
      report += await _ingestOne(message, accounts, batch);
    }
    if (report.added > 0) await _closeOwnTransfers();
    if (report.added > 0 || report.matched > 0) {
      _log.info('ingested read=${report.read} added=${report.added} matched=${report.matched}');
    }
    return report;
  }

  Future<List<LedgerAccount>> _accounts() async => [
    ...await _ledger.accounts(AccountKind.bank),
    ...await _ledger.accounts(AccountKind.creditCard),
  ];

  Future<IngestReport> _ingestOne(IncomingSms message, List<LedgerAccount> accounts, String? batch) async {
    const skipped = IngestReport(read: 1, skipped: 1);
    final parsed = parseSms(address: message.address, body: message.body, receivedAt: message.receivedAt);
    final from = parsed?.senderCode;
    if (parsed == null || from == null) {
      // Not a payment yet: information for the Agenda, never an item here.
      if (parseUpcomingDebit(address: message.address, body: message.body) case final debit?) {
        await _tasks.noteBankDebit(
          name: debit.payee,
          amountPaise: debit.amountPaise,
          due: debit.due,
          toldAt: message.receivedAt,
          cardCode: senderCode(message.address),
          cardLast4: debit.cardLast4,
          reference: debit.reference,
        );
      }
      return skipped;
    }
    final identity = smsIdentity(from, message.body);
    if (await _dao.hasIdentity({identity, _pastedIdentity(message.body)})) return skipped;
    // The bank it is about: an app that paid a card bill names the card's.
    final sender = _cardBankCode(parsed) ?? from;
    // "Not a payment · ignore messages like this".
    for (final code in {sender, from}) {
      if (await _dao.isIgnored(smsPatternIdentity(code, message.body))) return skipped;
    }
    final found = await _detailsOf(
      parsed,
      sender: sender,
      identity: identity,
      body: message.body,
      receivedAt: message.receivedAt,
      accounts: accounts,
    );
    if (await _hasReference(found)) return skipped;
    return switch ((await _keep(found, batch: batch)).outcome) {
      PasteOutcome.added => const IngestReport(read: 1, added: 1),
      PasteOutcome.matched => const IngestReport(read: 1, matched: 1),
      PasteOutcome.already || PasteOutcome.none => skipped,
    };
  }

  // --- Bank emails ---------------------------------------------------------

  /// The longest email text read. The owner's banks' alert emails are
  /// under two thousand characters.
  static const emailMax = 4000;

  /// Adds bank emails to the Review Inbox (Phase 6, ADR 0019). Each one is
  /// read by the SMS rules, without its greeting and advice ([parseEmail]),
  /// as an email has no SMS sender. One that tells of a payment its SMS told
  /// already is kept once ([_twinOf]). Only one sent to a saved alert email
  /// is read. Its bank is the
  /// bank of the accounts and cards that use that address, and among them the
  /// address picks the account when the digits fit more than one. Read twice,
  /// it is kept once.
  Future<IngestReport> ingestEmails(Iterable<IncomingEmail> emails) async {
    var report = const IngestReport();
    final accounts = await _accounts();
    for (final email in emails) {
      report += await _ingestEmail(email, accounts);
    }
    if (report.added > 0) await _closeOwnTransfers();
    if (report.added > 0 || report.matched > 0) {
      _log.info('emails read=${report.read} added=${report.added} matched=${report.matched}');
    }
    return report;
  }

  Future<IngestReport> _ingestEmail(IncomingEmail email, List<LedgerAccount> accounts) async {
    const skipped = IngestReport(read: 1, skipped: 1);
    final body = email.text.trim();
    if (body.isEmpty || body.length > emailMax) return skipped;
    final users = [
      for (final account in accounts)
        if (account.alertEmail == email.address) account,
    ];
    if (users.isEmpty) return skipped;
    final parsed = parseEmail(body: body, now: email.postedAt);
    if (parsed == null) return skipped;
    final banks = {for (final account in users) ?account.bankCode};
    final sender =
        _cardBankCode(parsed) ??
        (banks.length == 1 ? banks.single : null) ??
        bankNamedIn([?email.sender, body].join('\n'))?.code;
    final identity = smsIdentity(sender ?? '', body);
    if (await _dao.hasIdentity({identity, _pastedIdentity(body)})) return skipped;
    if (sender != null && await _dao.isIgnored(smsPatternIdentity(sender, body))) return skipped;
    final chosen = _match(sender, parsed.digits, parsed.method, users, isPasted: false);
    final found = await _detailsOf(
      parsed,
      sender: sender,
      identity: identity,
      body: body,
      receivedAt: email.postedAt,
      accounts: chosen == null ? accounts : [chosen],
      isEmail: true,
    );
    if (await _hasReference(found)) return skipped;
    return switch ((await _keep(found)).outcome) {
      PasteOutcome.added => const IngestReport(read: 1, added: 1),
      PasteOutcome.matched => const IngestReport(read: 1, matched: 1),
      PasteOutcome.already || PasteOutcome.none => skipped,
    };
  }

  static String? _cardBankCode(ParsedSms parsed) {
    final bank = parsed.cardBank;
    return bank == null ? null : bankCalled(bank)?.code;
  }

  // --- Pasted messages -----------------------------------------------------

  /// The longest text read as one message. A bank's are far shorter. An
  /// email may be as long as [emailMax].
  static const pasteMax = 1600;

  /// What [text] holds, for the paste sheet. Nothing is saved, and the text
  /// is not kept.
  Future<PastedMessage> readPasted(String text) async {
    final (status, found) = await _readPasted(text);
    return PastedMessage(status, found == null ? null : _preview(found));
  }

  /// Adds what [text] holds to the Review Inbox. It is read again here, so
  /// what came by SMS meanwhile is not added twice. Only when it was added,
  /// `itemId` is its id.
  ///
  /// Ignored patterns are for what Loopd finds by itself: this one the owner
  /// asked for.
  Future<({PasteOutcome outcome, String? itemId})> addPasted(String text) => _db.transaction(() async {
    final (status, found) = await _readPasted(text);
    if (found == null) {
      return (outcome: status == PasteStatus.already ? PasteOutcome.already : PasteOutcome.none, itemId: null);
    }
    final kept = await _keep(found);
    _log.info('pasted outcome=${kept.outcome.name}');
    return kept;
  });

  Future<(PasteStatus, _Found?)> _readPasted(String text) async {
    final body = text.trim();
    // A pasted or shared bank email is read without its greeting and advice
    // (Phase 6, part 4).
    final email = looksLikeEmail(body);
    if (body.isEmpty || body.length > (email ? emailMax : pasteMax)) return (PasteStatus.none, null);
    final now = _clock();
    final parsed = email ? parseEmail(body: body, now: now) : parsePasted(body: body, now: now);
    if (parsed == null) return (PasteStatus.none, null);
    final identity = _pastedIdentity(body);
    final senders = {...knownSenderCodes, ...await _dao.senderCodes()};
    if (await _dao.hasIdentity({identity, for (final code in senders) smsIdentity(code, body)})) {
      return (PasteStatus.already, null);
    }
    final found = await _detailsOf(
      parsed,
      sender: _cardBankCode(parsed) ?? bankNamedIn(body)?.code,
      identity: identity,
      body: body,
      // Pairs compare when messages came, so an old one counts on its own
      // day and not on the day it was pasted.
      receivedAt: parsed.dateFromMessage ? parsed.occurredAt : now,
      accounts: await _accounts(),
      isPasted: true,
    );
    final again =
        await _hasReference(found) ||
        (parsed.channel == billAppChannel &&
            await _dao.hasAppBill(billAppChannel, found.sender, parsed.digits, parsed.amountPaise));
    return again ? (PasteStatus.already, null) : (PasteStatus.found, found);
  }

  /// A pasted message has no sender, so its text alone is its identity. No
  /// SMS has an empty sender, so the two never clash.
  static String _pastedIdentity(String body) => smsIdentity('', body);

  static InboxItem _preview(_Found found) => InboxItem(
    id: '',
    transactionId: '',
    kind: found.kind,
    amountPaise: found.parsed.amountPaise,
    occurredAt: found.parsed.occurredAt,
    receivedAt: found.receivedAt,
    senderCode: found.sender,
    method: found.method,
    channel: found.channel == billAppChannel ? null : found.channel,
    isFromBillApp: found.channel == billAppChannel,
    last4: found.parsed.digits,
    payee: found.parsed.payee,
    toPerson: found.parsed.toPerson,
    accountId: found.account?.id,
    categoryId: found.categoryId,
    isPasted: true,
  );

  // --- Keeping what was read ------------------------------------------------

  Future<_Found> _detailsOf(
    ParsedSms parsed, {
    required String? sender,
    required String identity,
    required String body,
    required DateTime receivedAt,
    required List<LedgerAccount> accounts,
    bool isPasted = false,
    bool isEmail = false,
  }) async {
    final told = parsed.toldByReceiver;
    var account = _match(sender, parsed.digits, parsed.method, accounts, isPasted: isPasted);
    if (told) account ??= await _lastAccount(parsed.payee!, accounts);
    final merchantKey = _merchantKey(parsed.payee);
    final remembered = merchantKey == null ? null : await _dao.rememberedCategory(merchantKey);
    return _Found(
      parsed: parsed,
      sender: sender,
      identity: identity,
      body: body,
      receivedAt: receivedAt,
      account: account,
      method: _methodOf(parsed, account),
      categoryId: remembered ?? (told ? await _toldCategory(parsed.payee!) : null),
      isPasted: isPasted,
      isEmail: isEmail,
    );
  }

  /// The account a payment told by who was paid comes from: its message names
  /// none, so the one the last payment to [payee] was saved from, or the only
  /// bank account (owner, 12 and 26 Dec 2026: a pension, a SIP, an insurance).
  /// Otherwise the owner picks it once, on Review.
  Future<LedgerAccount?> _lastAccount(String payee, List<LedgerAccount> accounts) async {
    final banks = [
      for (final account in accounts)
        if (account.kind == AccountKind.bank) account,
    ];
    final last = await _dao.lastConfirmedTransaction(payee);
    final paidFrom = last == null ? null : (await _ledger.getExpense(last))?.fundingAccountId;
    for (final account in banks) {
      if (account.id == paidFrom) return account;
    }
    return banks.length == 1 ? banks.single : null;
  }

  /// Insurance for a PLI premium and Investments for a pension or SIP, unless
  /// the category is gone.
  Future<String?> _toldCategory(String payee) async {
    final wanted = payee == pliPayee ? insuranceCategoryId : investmentsCategoryId;
    return (await _ledger.categories()).where((category) => category.id == wanted).firstOrNull?.id;
  }

  /// Whether [row] was told by who was paid and not by a bank
  /// ([ParsedSms.toldByReceiver]): the bank may tell the same payment too.
  static bool _toldByReceiver(CaptureDraft row) =>
      row.kind == InboxKind.spend.db &&
      row.method == PaymentMethod.autoDebit.db &&
      row.last4 == null &&
      (row.senderCode == null || bankOfCode(row.senderCode!) == null);

  /// Whether this payment is kept already, by its bank reference.
  Future<bool> _hasReference(_Found found) async {
    final reference = found.parsed.reference;
    if (reference == null) return false;
    final sure = looksLikeReference(reference);
    // With no sender, a word read as a reference says nothing.
    if (found.isPasted && !sure) return false;
    return _dao.hasReference(
      found.sender,
      reference,
      found.parsed.amountPaise,
      kind: found.kind.db,
      method: found.method?.db,
      isPasted: found.isPasted,
      acrossPasted: sure,
    );
  }

  /// Adds [found] to the inbox, or attaches it to the expense, loan or
  /// repayment that was typed in by hand.
  Future<({PasteOutcome outcome, String? itemId})> _keep(_Found found, {String? batch}) {
    final _Found(:parsed, :kind, :account, :method) = found;
    final id = _newId();
    final now = _now;

    return _db.transaction(() async {
      var status = 'pending';
      String? evidenceFor;
      if ((kind == InboxKind.spend || kind == InboxKind.moneyIn) && account != null) {
        // Typed in by hand already: attach the message, do not add it again.
        for (final candidate in await _ledger.recordedLike(
          amountPaise: parsed.amountPaise,
          accountId: account.id,
          around: parsed.occurredAt,
          moneyIn: kind == InboxKind.moneyIn,
        )) {
          if (!await _dao.hasSource(candidate)) {
            evidenceFor = candidate;
            status = 'linked';
            break;
          }
        }
      }
      // The SMS and the email of one payment: the second is kept closed, as
      // a copy of the first, so the payment waits once (Phase 6, part 3).
      final twin = evidenceFor == null ? await _twinOf(found) : null;
      if (twin != null) status = 'dismissed';
      final added = await _dao.insertDraft(
        CaptureDraftsCompanion.insert(
          id: id,
          identity: found.identity,
          source: found.source,
          senderCode: Value(found.sender),
          // Evidence and a copy need only the details, not the text.
          body: Value(status == 'pending' ? found.body : null),
          receivedAt: found.receivedAt.toUtc().millisecondsSinceEpoch,
          occurredAt: parsed.occurredAt.toUtc().millisecondsSinceEpoch,
          kind: kind.db,
          amountPaise: parsed.amountPaise,
          method: Value(method?.db),
          channel: Value(found.channel),
          last4: Value(parsed.digits),
          payee: Value(parsed.payee),
          toPerson: Value(parsed.toPerson),
          reference: Value(parsed.reference),
          accountId: Value(account?.id),
          categoryId: Value(found.categoryId),
          status: status,
          transactionId: evidenceFor ?? _newId(),
          batch: Value(batch),
          settledWith: Value(twin),
          createdAt: now,
          updatedAt: now,
        ),
      );
      if (!added) return (outcome: PasteOutcome.already, itemId: null);
      if (twin != null) {
        _log.info('kept once source=${found.source}');
        return (outcome: PasteOutcome.already, itemId: null);
      }
      if (evidenceFor != null) {
        await _dao.addSource(id, evidenceFor, 'evidence', now);
        return (outcome: PasteOutcome.matched, itemId: null);
      }
      // Its card bill was answered already: it is not asked about again.
      if (kind == InboxKind.cardPayment && (await _closeLateCopies()).contains(id)) {
        return (outcome: PasteOutcome.already, itemId: null);
      }
      return (outcome: PasteOutcome.added, itemId: id);
    });
  }

  /// How far apart an SMS and an email of one payment can be.
  static const twinWindow = Duration(minutes: 30);

  /// The item that told of [found]'s payment already, from another source:
  /// its SMS for a bank email, its email for an SMS, either for something
  /// pasted. The same kind and amount, the same account or card, and within
  /// [twinWindow]. An item has one copy at most, and when more than one could
  /// be the one, none is chosen: both stay for the owner, as for card bills.
  /// A card bill has its own copies, its SMS and email included ([billCopies]).
  ///
  /// An item already answered counts too, whether it was saved, dismissed,
  /// or dismissed as one half of a self transfer (owner, 12 Dec 2026: a
  /// transfer's bank email came back as a new card after its SMS pair was
  /// dealt with). Only an item that is itself a copy is passed over.
  Future<String?> _twinOf(_Found found) async {
    if (found.kind == InboxKind.cardPayment) return null;
    final at = found.parsed.occurredAt.toUtc().millisecondsSinceEpoch;
    final window = twinWindow.inMilliseconds;
    final accounts = {for (final account in await _accounts()) account.id: account};
    final candidates = <CaptureDraft>[];
    for (final row in await _dao.sameAmountAround(
      kind: found.kind.db,
      amountPaise: found.parsed.amountPaise,
      sources: {'sms', 'email', 'paste'}.difference({found.source}),
      from: at - window,
      to: at + window,
    )) {
      if (await _isCopy(row)) continue;
      if (!_sameAccount(found, row, accounts) || await _dao.hasCopy(row.id, row.kind)) continue;
      candidates.add(row);
    }
    return candidates.length == 1 ? candidates.single.id : null;
  }

  /// Whether [row] is the copy of another item of its own kind (its SMS or
  /// email twin, or a card bill told twice). A self transfer's arriving half
  /// points at the money that left, of another kind: that is not a copy.
  Future<bool> _isCopy(CaptureDraft row) async {
    final first = row.settledWith;
    if (first == null) return false;
    final other = await _dao.getDraft(first);
    return other == null || other.kind == row.kind;
  }

  /// Whether [found] and [row] are about the same account or card: the same
  /// saved one, or the same bank and four digits. When only one of them was
  /// matched to a saved account (an SMS whose digits the bank leaves out, an
  /// email naming the bank in other words), the other one's bank and digits
  /// must fit that account (owner, 12 Dec 2026: a card tap was shown twice).
  static bool _sameAccount(_Found found, CaptureDraft row, Map<String, LedgerAccount> accounts) {
    final account = found.account?.id;
    final other = row.accountId;
    if (account != null && other != null) return account == other;
    final digits = found.parsed.digits;
    final sender = found.sender;
    final otherSender = row.senderCode;
    if (account == null && other == null) {
      return digits?.length == 4 &&
          digits == row.last4 &&
          sender != null &&
          otherSender != null &&
          bankCodeOfSender(sender) == bankCodeOfSender(otherSender);
    }
    // One side has a saved account: the other must be of its bank, with no
    // digits that say otherwise.
    final saved = account != null ? found.account : accounts[other];
    final (unmatchedSender, unmatchedDigits) = account != null ? (otherSender, row.last4) : (sender, digits);
    if (saved == null || unmatchedSender == null || saved.bankCode == null) return false;
    if (bankCodeOfSender(unmatchedSender) != bankCodeOfSender(saved.bankCode!)) return false;
    final savedDigits = saved.last4;
    if (unmatchedDigits == null || savedDigits == null) return true;
    return sameEnding(savedDigits, unmatchedDigits);
  }

  /// The saved account or card the message is about: the same bank by its
  /// sender code, and the same ending. An SMS or a bank account can have only
  /// three digits, so as many as both have are compared. When more than one
  /// fits, none is chosen (owner, 1 Dec 2026).
  ///
  /// Two digits are easy to share by chance, so they only confirm the bank's
  /// one account (or card) of that kind. With no digits, it is that one.
  ///
  /// A pasted message always needs four digits: the only bank it names may
  /// be who was paid.
  static LedgerAccount? _match(
    String? senderCode,
    String? digits,
    SmsMethod by,
    List<LedgerAccount> accounts, {
    required bool isPasted,
  }) {
    if (senderCode == null || (isPasted && digits?.length != 4)) return null;
    final sameBank = _ofBank(senderCode, by, accounts);
    if (digits != null) {
      if (digits.length < 3 && sameBank.length != 1) return null;
      final fits = _fitting(digits, sameBank);
      return fits.length == 1 ? fits.single : null;
    }
    // No digits: only a bank whose kind is known and has exactly one.
    if (by == SmsMethod.unknown) return null;
    return sameBank.length == 1 ? sameBank.single : null;
  }

  static List<LedgerAccount> _ofBank(String senderCode, SmsMethod by, List<LedgerAccount> accounts) {
    final code = bankCodeOfSender(senderCode);
    final kinds = switch (by) {
      SmsMethod.card => {AccountKind.creditCard},
      SmsMethod.upi => {AccountKind.bank},
      SmsMethod.unknown => {AccountKind.bank, AccountKind.creditCard},
    };
    return [
      for (final account in accounts)
        if (account.bankCode == code && kinds.contains(account.kind)) account,
    ];
  }

  static List<LedgerAccount> _fitting(String digits, List<LedgerAccount> accounts) => [
    for (final account in accounts)
      if (account.last4 case final saved? when sameEnding(saved, digits)) account,
  ];

  /// How a kept item was paid, as its message said.
  static SmsMethod _methodOfRow(CaptureDraft row) => switch (row.method) {
    null => SmsMethod.unknown,
    'credit_card' => SmsMethod.card,
    _ => SmsMethod.upi,
  };

  /// Matches the waiting items again, after an account or card was added,
  /// changed or removed (owner, 29 Nov 2026): a payment read before its card
  /// was saved gets the card, and the method when the message did not say.
  /// It also takes a shop's remembered category when it has none. Returns
  /// how many changed. Dismissed money that arrived is matched too, because
  /// it can still be half of a pair.
  ///
  /// While an item has its text, its digits are read again first: Loopd used
  /// to leave out fewer than four (owner, 1 Dec 2026).
  Future<int> rematch() => _db.transaction(() async {
    final accounts = await _accounts();
    var changed = 0;
    for (final row in [...await _dao.pending(), ...await _dao.dismissedArrivals()]) {
      // Loopd made it, for a saved card: there is nothing to read again.
      if (row.source == 'bill') continue;
      final digits = _digitsAgain(row);
      var account = _match(row.senderCode, digits, _methodOfRow(row), accounts, isPasted: row.source == 'paste');
      if (_toldByReceiver(row) && row.payee != null) account ??= await _lastAccount(row.payee!, accounts);
      final method =
          row.method ??
          switch (account?.kind) {
            AccountKind.creditCard => PaymentMethod.creditCard.db,
            AccountKind.bank => PaymentMethod.upi.db,
            _ => null,
          };
      final key = _merchantKey(row.payee);
      final category = row.categoryId ?? (key == null ? null : await _dao.rememberedCategory(key));
      final same = digits == row.last4 && account?.id == row.accountId;
      if (same && method == row.method && category == row.categoryId) continue;
      await _dao.updateDraft(
        row.id,
        CaptureDraftsCompanion(
          last4: Value(digits),
          accountId: Value(account?.id),
          method: Value(method),
          categoryId: Value(category),
          updatedAt: Value(_now),
        ),
      );
      changed++;
    }
    if (changed > 0) _log.info('rematched changed=$changed');
    // A card saved just now can show that two messages are one bill.
    await _closeLateCopies();
    // Or that two are one self transfer.
    if (changed > 0) await _closeOwnTransfers();
    return changed;
  });

  /// The digits in [row]'s text, or the kept ones once the text is gone. The
  /// sender does not change them.
  static String? _digitsAgain(CaptureDraft row) {
    final body = row.body;
    if (body == null) return row.last4;
    final receivedAt = DateTime.fromMillisecondsSinceEpoch(row.receivedAt);
    return parsePasted(body: body, now: receivedAt)?.digits ?? row.last4;
  }

  // --- Card bills told twice -----------------------------------------------

  /// The second messages about one card bill, each with the first one's id
  /// (see [billCopies]). Worked out each time, like pairs.
  Future<Map<String, String>> _billCopies([List<InboxItem>? items]) async {
    final waiting = (items ?? await pending()).where(isCardSideBill).toList();
    if (waiting.isEmpty) return const {};
    final answered = await _dao.answeredCardBills();
    final ids = {for (final item in waiting) item.id, for (final row in answered) row.id};
    // Joined to another message already: a bill has one copy at most.
    final joined = {
      for (final row in answered)
        if (ids.contains(row.settledWith)) ...[row.id, row.settledWith],
    };
    return billCopies(
      [
        for (final item in waiting)
          if (!joined.contains(item.id)) item,
      ],
      answered: [
        for (final row in answered)
          if (!joined.contains(row.id)) _item(row),
      ],
    );
  }

  /// Closes [id] as the copy of card bill [first], so it never waits or
  /// counts as money that arrived. Its text goes too.
  Future<void> _closeCopy(String id, String first, {String status = 'dismissed'}) => _dao.updateDraft(
    id,
    CaptureDraftsCompanion(
      status: Value(status),
      body: const Value(null),
      settledWith: Value(first),
      updatedAt: Value(_now),
    ),
  );

  /// Closes the waiting copy of [row], when it is a card bill being answered.
  Future<void> _closeCopyOf(CaptureDraft row, {String status = 'dismissed'}) async {
    if (!isCardSideBill(_item(row))) return;
    for (final MapEntry(key: copy, value: first) in (await _billCopies()).entries) {
      if (first == row.id) await _closeCopy(copy, first, status: status);
    }
  }

  /// Closes the copies whose card bill was answered before they came.
  /// Returns their ids.
  Future<Set<String>> _closeLateCopies() async {
    final copies = await _billCopies();
    final closed = <String>{};
    for (final MapEntry(key: copy, value: first) in copies.entries) {
      if ((await _dao.getDraft(first))?.status == 'pending') continue;
      await _closeCopy(copy, first);
      closed.add(copy);
    }
    return closed;
  }

  /// Undo for [row]: the copy closed with its card bill waits again too.
  Future<void> _reopenCopyOf(CaptureDraft row) async {
    if (!isCardSideBill(_item(row))) return;
    for (final copy in await _dao.copiesOf(row.id)) {
      await _dao.updateDraft(
        copy.id,
        CaptureDraftsCompanion(status: const Value('pending'), settledWith: const Value(null), updatedAt: Value(_now)),
      );
    }
  }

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

  static String? _merchantKey(String? payee) => SpendingEntry.shopKeyOf(payee);

  // --- The Review Inbox ---------------------------------------------------

  /// Emits once now and again after every change the Review Inbox would
  /// show, such as a card's "payment received" message.
  Stream<void> watchChanges() => _dao.watchInboxChanges();

  /// What was paid towards card [accountId]'s bill from [from] up to [to]
  /// (end excluded), from its "payment received" messages (Phase 6, part 5).
  /// A message that is another's copy, as the Review Inbox shows them, is
  /// counted once.
  Future<int> cardBillPaid(String accountId, DateTime from, DateTime to) async =>
      (await cardBillPayments(accountId, from, to)).paise;

  /// The same, with when the last of them came; null when none did.
  Future<({int paise, DateTime? last})> cardBillPayments(String accountId, DateTime from, DateTime to) async {
    final payments = await cardBillPaymentList(accountId, from, to);
    return (paise: payments.fold(0, (sum, payment) => sum + payment.paise), last: payments.lastOrNull?.at);
  }

  /// Each of them, oldest first.
  Future<List<({int paise, DateTime at})>> cardBillPaymentList(String accountId, DateTime from, DateTime to) async {
    final payments = await _dao.cardBillPayments(
      accountId,
      from: from.toUtc().millisecondsSinceEpoch,
      to: to.toUtc().millisecondsSinceEpoch,
    );
    if (payments.isEmpty) return const [];
    final copies = await _billCopies();
    return [
      for (final payment in [...payments]..sort((a, b) => a.at.compareTo(b.at)))
        if (!copies.containsKey(payment.id))
          (paise: payment.paise, at: DateTime.fromMillisecondsSinceEpoch(payment.at)),
    ];
  }

  /// What waits for the owner, as it changes: single items, the pairs
  /// shown as one card each, ticket SMS and show tickets.
  Stream<InboxView> watchView() => _dao.watchInboxChanges().asyncMap((_) => view());

  /// The same, read once. A second message about one card bill is left out:
  /// it goes wherever the first one goes.
  Future<InboxView> view() async {
    final split = await _dao.allSplitPairs();
    final view = await _paired(split);
    final same = await _savedAlready([
      for (final item in view.items)
        if (!split.contains((item.id, item.id))) item,
    ]);
    return InboxView(
      items: [
        for (final item in view.items)
          if (!same.containsKey(item.id)) item,
      ],
      pairs: view.pairs,
      same: [
        for (final item in view.items)
          if (same[item.id] case final saved?) SamePayment(item, saved),
      ],
      lent: view.lent,
      tickets: [for (final row in await _dao.pendingTickets()) ticketDraftOf(row)],
      shows: await ShowsEngine(_db).pending(),
      refunds: {
        for (final item in view.items)
          if (item.isCardRefund) item.id: ?await _refundOf(item),
      },
      ownTransfers: await _ownTransfers(),
    );
  }

  /// The waiting payments, put together into pairs.
  Future<InboxView> _paired(Set<(String, String)> split) async {
    final waiting = await pending();
    final copies = await _billCopies(waiting);
    return pairUp(
      [
        for (final item in waiting)
          if (!copies.containsKey(item.id)) item,
      ],
      ownName: await ProfileNameStore(_db).load(),
      dismissed: [for (final row in await _dao.dismissedArrivals()) _item(row)],
      split: split,
    );
  }

  // --- Self transfers that are sure ----------------------------------------

  /// How long a self transfer that was not asked about stays in the inbox as
  /// a line.
  static const ownTransferLine = Duration(days: 7);

  Future<List<OwnTransfer>> _ownTransfers() async {
    final since = _clock().subtract(ownTransferLine).toUtc().millisecondsSinceEpoch;
    return [
      for (final row in await _dao.ownTransfers(since))
        OwnTransfer(
          id: row.id,
          amountPaise: row.amountPaise,
          at: DateTime.fromMillisecondsSinceEpoch(row.occurredAt),
          fromId: row.accountId,
          toId: row.ownTransferTo!,
        ),
    ];
  }

  /// The UPI ID a message says was paid. Who was paid can be only a part of
  /// it, or the name the bank shows for it. "From" is the owner's side.
  static final _paidId = RegExp(
    r'\b(?:to|towards)\s+(?:(?:vpa|upi(?:\s+id)?)\s*:?\s*)?([a-z0-9][a-z0-9._-]*@[a-z][a-z0-9]+)',
    caseSensitive: false,
  );

  /// Closes the self transfers there is no doubt about, without asking
  /// (owner, 31 Dec 2026): both banks gave the same reference, or the money
  /// went to one of the owner's own saved UPI IDs. The name alone, or the
  /// amount alone, still asks. Nothing is saved as spending, and
  /// [undoOwnTransfer] makes it a payment again.
  Future<void> _closeOwnTransfers() => _db.transaction(() async {
    final ownIds = await UpiIdBook(_db).accounts();
    final split = await _dao.allSplitPairs();
    final waiting = await _paired(split);
    final name = await ProfileNameStore(_db).load();
    // A friend can send the same amount on the same day: only what says
    // nobody, or the owner, is taken as the other half.
    bool fromOwner(InboxItem into) {
      final sender = into.payee;
      return sender == null || ownIds.containsKey(cleanUpiId(sender)) || matchOwnName(name, sender) != NameMatch.none;
    }

    var closed = 0;
    Future<void> close(InboxItem out, InboxItem? into, String to, PairEvidence evidence) async {
      await dismissPair(InboxPair(out: out, into: into, kind: PairKind.transfer, evidence: evidence));
      await _dao.updateDraft(out.id, CaptureDraftsCompanion(ownTransferTo: Value(to)));
      closed++;
    }

    for (final (out, pair) in [
      for (final pair in waiting.pairs) (pair.out, pair),
      for (final item in waiting.items) (item, null),
    ]) {
      if (pair != null && pair.kind == PairKind.transfer && pair.evidence == PairEvidence.sameReference) {
        await close(out, pair.into, pair.into!.accountId!, pair.evidence);
        continue;
      }
      if (out.kind != InboxKind.spend || out.method?.fundingKind != AccountKind.bank) continue;
      final to = ownIds[_paidId.firstMatch(out.body ?? '')?[1]?.toLowerCase()];
      if (to == null || to == out.accountId || split.contains((out.id, out.id))) continue;
      final into = pair?.into;
      await close(
        out,
        into != null && into.accountId == to && fromOwner(into) ? into : null,
        to,
        PairEvidence.yourName,
      );
    }

    // The other bank's message can come after its transfer was closed.
    final arrived = [
      for (final item in (await _paired(split)).items)
        if (item.kind == InboxKind.moneyIn && item.accountId != null && fromOwner(item)) item,
    ];
    if (arrived.isNotEmpty) {
      final since = _clock().subtract(ownTransferLine).toUtc().millisecondsSinceEpoch;
      for (final row in await _dao.ownTransfers(since)) {
        if (await _dao.arrivalOf(row.id) != null) continue;
        final out = _item(row);
        final fits = [
          for (final item in arrived)
            if (item.accountId == row.ownTransferTo &&
                item.amountPaise == out.amountPaise &&
                item.receivedAt.difference(out.receivedAt).abs() <= pairWindow)
              item,
        ];
        if (fits.length != 1) continue;
        await dismiss(fits.single.id);
        await _dao.updateDraft(fits.single.id, CaptureDraftsCompanion(settledWith: Value(row.id)));
        arrived.remove(fits.single);
      }
    }
    if (closed > 0) _log.info('own_transfers closed=$closed');
  });

  /// "Undo" on a self transfer that was not asked about: it was a payment.
  /// It waits in the inbox as one, and is never closed by itself again.
  Future<void> undoOwnTransfer(String id) => _db.transaction(() async {
    final row = await _dao.getDraft(id) ?? (throw const InboxException(InboxFailure.notFound));
    if (row.status != 'dismissed' || row.ownTransferTo == null) {
      throw const InboxException(InboxFailure.alreadyHandled);
    }
    if (await _dao.arrivalOf(id) case final arrived?) await restore(arrived.id);
    await restore(id);
    await _dao.updateDraft(id, const CaptureDraftsCompanion(ownTransferTo: Value(null)));
    await _dao.addSplitPair(id, id, _now);
  });

  /// The purchases the refund [item] may be for, the likeliest first (30f).
  Future<List<SpendingEntry>> refundPurchases(InboxItem item) =>
      _ledger.refundPurchases(cardId: item.accountId!, amountPaise: item.amountPaise, at: item.occurredAt);

  /// The only purchase with [item]'s own amount; null when there is none, or
  /// more than one.
  Future<SpendingEntry?> _refundOf(InboxItem item) async {
    final same = (await refundPurchases(item)).where((e) => e.amountPaise == item.amountPaise).toList();
    return same.length == 1 ? same.single : null;
  }

  /// How far apart the two messages of one payment, or a payment typed in and
  /// its message, can be before Loopd asks: a debit can come days later.
  static const sameWindow = Duration(days: 7);

  /// Which of [items] may be saved already, and as what (mockup 26e; owner,
  /// 26 Dec 2026). The same amount within [sameWindow], and one of the two is
  /// not the bank's own word:
  /// - saved from the message of who was paid, such as a fund, and now the
  ///   bank tells it, or the other way round;
  /// - saved with Paid in the Agenda, and no message has told it yet.
  ///
  /// Two messages from a bank are two payments, and are never asked about.
  Future<Map<String, SpendingEntry>> _savedAlready(List<InboxItem> items) async {
    final spends = [
      for (final item in items)
        if (item.kind == InboxKind.spend && !item.isBillAdjustment) item,
    ];
    if (spends.isEmpty) return const {};
    final days = [for (final item in spends) item.occurredAt]..sort();
    final entries = [
      for (final entry in (await _ledger.spending(
        days.first.subtract(sameWindow),
        days.last.add(sameWindow + const Duration(days: 1)),
      )).entries)
        if (!entry.isRefund && entry.method != PaymentMethod.cash) entry,
    ];
    if (entries.isEmpty) return const {};
    final agenda = {for (final task in await _tasks.tasks()) ?task.expenseId};
    final sources = <String, List<CaptureDraft>>{};
    final found = <String, SpendingEntry>{};
    for (final item in spends) {
      Duration apart(SpendingEntry entry) => entry.occurredAt.difference(item.occurredAt).abs();
      final near = [
        for (final entry in entries)
          if (entry.billPaise == item.amountPaise && apart(entry) <= sameWindow) entry,
      ]..sort((a, b) => apart(a).compareTo(apart(b)));
      if (near.isEmpty) continue;
      final row = await _dao.getDraft(item.id);
      if (row == null) continue;
      final told = _toldByReceiver(row);
      for (final entry in near) {
        final from = sources[entry.id] ??= await _dao.draftsOf(entry.id);
        final same = told
            ? from.isEmpty || (from.length == 1 && !_toldByReceiver(from.single) && _autoDebit(from.single))
            : from.isEmpty
            ? agenda.contains(entry.id)
            : from.length == 1 && _toldByReceiver(from.single);
        if (same) {
          found[item.id] = entry;
          break;
        }
      }
    }
    return found;
  }

  static bool _autoDebit(CaptureDraft row) =>
      row.method == PaymentMethod.autoDebit.db || row.method == PaymentMethod.netBanking.db;

  /// "Yes, the same": item [id] tells of the saved [expenseId], so nothing is
  /// added. The message is kept as its evidence, without its text.
  Future<void> linkSame(String id, String expenseId) => _db.transaction(() async {
    await _unanswered(id);
    if (await _ledger.getExpense(expenseId) == null) throw const InboxException(InboxFailure.alreadyHandled);
    final now = _now;
    await _dao.addSource(id, expenseId, 'evidence', now);
    await _dao.updateDraft(
      id,
      CaptureDraftsCompanion(
        status: const Value('linked'),
        transactionId: Value(expenseId),
        body: const Value(null),
        updatedAt: Value(now),
      ),
    );
  });

  /// Undo after "Yes, the same": it waits, and asks, again.
  Future<void> undoLinkSame(String id) => _db.transaction(() async {
    final row = await _dao.getDraft(id) ?? (throw const InboxException(InboxFailure.notFound));
    if (row.status != 'linked') throw const InboxException(InboxFailure.alreadyHandled);
    await _dao.removeSource(id);
    await _dao.updateDraft(
      id,
      CaptureDraftsCompanion(status: const Value('pending'), transactionId: Value(_newId()), updatedAt: Value(_now)),
    );
  });

  /// "No, another one": item [id] is a payment of its own, and is not asked
  /// about again.
  Future<void> keepSeparate(String id) => _db.transaction(() async {
    await _unanswered(id);
    await _dao.addSplitPair(id, id, _now);
  });

  /// Every waiting message, newest first, with both halves of a pair and
  /// second messages about one card bill.
  Future<List<InboxItem>> pending() async {
    final accounts = await _accounts();
    return [for (final row in await _dao.pending()) _item(row, accounts)];
  }

  /// The card bill adjustment for [accountId]'s bill made on [billingDate]
  /// (B5), while it waits; null when there is none, or it was answered.
  Future<InboxItem?> waitingBillAdjustment(String accountId, DateTime billingDate) async {
    final row = await _dao.draftWithIdentity(billAdjustmentIdentity(accountId, billingDate));
    return row == null || row.status != 'pending' ? null : _item(row);
  }

  /// Keeps the adjustment for a card bill paid [extraPaise] more than its
  /// expenses (B5, B6), waiting in the Review Inbox under [categoryId], with
  /// [text] saying why. One per bill: while it waits it follows the bill,
  /// and once answered it is left as it is. With no extra, a waiting one is
  /// removed. True when anything changed.
  Future<bool> keepBillAdjustment({
    required String accountId,
    required DateTime billingDate,
    required int extraPaise,
    required DateTime at,
    required String payee,
    required String categoryId,
    required String text,
  }) => _db.transaction(() async {
    final identity = billAdjustmentIdentity(accountId, billingDate);
    final row = await _dao.draftWithIdentity(identity);
    final now = _now;
    final when = at.toUtc().millisecondsSinceEpoch;
    if (extraPaise <= 0) {
      if (row == null || row.status != 'pending') return false;
      await _dao.deletePendingDraft(row.id);
      return true;
    }
    if (row == null) {
      return _dao.insertDraft(
        CaptureDraftsCompanion.insert(
          id: _newId(),
          identity: identity,
          source: 'bill',
          body: Value(text),
          receivedAt: now,
          occurredAt: when,
          kind: InboxKind.spend.db,
          amountPaise: extraPaise,
          method: Value(PaymentMethod.creditCard.db),
          payee: Value(payee),
          accountId: Value(accountId),
          categoryId: Value(categoryId),
          status: 'pending',
          transactionId: _newId(),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    if (row.status != 'pending') return false;
    if (row.amountPaise == extraPaise && row.occurredAt == when && row.body == text && row.payee == payee) return false;
    await _dao.updateDraft(
      row.id,
      CaptureDraftsCompanion(
        amountPaise: Value(extraPaise),
        occurredAt: Value(when),
        body: Value(text),
        payee: Value(payee),
        updatedAt: Value(now),
      ),
    );
    return true;
  });

  /// The ids of what was detected after [since] and still waits, and the
  /// time of the newest, for new notifications. Never a first import's.
  Future<({Set<String> ids, int newest})> detectedAfter(int since) async {
    final rows = await _dao.detectedAfter(since);
    return (
      ids: {for (final row in rows) row.id},
      newest: rows.fold(since, (newest, row) => max(newest, row.createdAt)),
    );
  }

  /// Runs [work] as one change: all of it happens, or none, and nothing else
  /// changes the inbox in between.
  Future<T> together<T>(Future<T> Function() work) => _db.transaction(work);

  /// What one import found, for its summary (mockup `SmsSetup.dc.html`,
  /// S4b): only what still waits. A pair counts when either half is in it.
  Future<InboxView> viewOfBatch(String batch) async {
    final all = await view();
    return InboxView(
      items: [
        for (final item in all.items)
          if (item.batch == batch) item,
      ],
      pairs: [
        for (final pair in all.pairs)
          if (pair.out.batch == batch || pair.into?.batch == batch) pair,
      ],
      same: [
        for (final same in all.same)
          if (same.item.batch == batch) same,
      ],
    );
  }

  /// Every shop named in a saved payment, in lower case with spaces tidied,
  /// with the category last chosen for it. The capture line uses them to
  /// pick a category (proposal section 10).
  Future<Map<String, String>> shopCategories() => _dao.rememberedShops();

  Future<InboxItem?> getItem(String id) async {
    final row = await _dao.getDraft(id);
    return row == null ? null : _item(row, await _accounts());
  }

  /// Looks Good: saves the item as an expense, as detected or with the
  /// owner's corrections in [expense]. Returns the expense's id. As
  /// detected, it must be ready: half of a pair never is, whatever a screen
  /// still shows. With [split], the bill is split (round 49): the expense is
  /// the owner's share of [InboxExpense.amountPaise], and each friend's
  /// share goes to Dues.
  Future<String> confirm(String id, {InboxExpense? expense, List<BillShare> split = const []}) =>
      _db.transaction(() async {
        final row = await _unanswered(id);
        if (split.isNotEmpty && row.kind != InboxKind.spend.db) throw const InboxException(InboxFailure.notSpending);
        return _save(
          row,
          expense ?? _asDetected(row, await view(), await _familyAccounts()),
          // Saved as Misc only because none was chosen: nothing to remember.
          chosen: expense != null || row.categoryId != null,
          split: split,
        );
      });

  Future<String> _save(
    CaptureDraft row,
    InboxExpense details, {
    required bool chosen,
    List<BillShare> split = const [],
  }) async {
    await _closeCopyOf(row);
    if (split.isEmpty) {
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
        notMine: details.notMine,
      );
    } else {
      await _ledger.recordSplit(
        id: row.transactionId,
        billPaise: details.amountPaise,
        method: details.method,
        fundingAccountId: details.fundingAccountId,
        categoryId: details.categoryId,
        occurredAt: details.occurredAt,
        merchant: details.merchant,
        note: details.note,
        channel: details.channel,
        shares: split,
      );
    }
    final now = _now;
    await _confirmed(row, now);
    // The next payment at this shop comes with the same category. It is
    // kept under the name in the SMS, because that is how the next message
    // writes it, even when the owner renames the shop.
    final key = _merchantKey(row.payee ?? details.merchant);
    if (key != null && chosen) await _dao.remember(key, details.categoryId, now);
    return row.transactionId;
  }

  /// Links [row] to what it was saved as, and removes its text.
  Future<void> _confirmed(CaptureDraft row, int now) async {
    await _dao.addSource(row.id, row.transactionId, 'primary', now);
    await _dao.updateDraft(
      row.id,
      CaptureDraftsCompanion(status: const Value('confirmed'), body: const Value(null), updatedAt: Value(now)),
    );
  }

  /// The owner changed the category of a saved expense: when it came from an
  /// SMS, its shop remembers the new one (owner, 30 Nov 2026).
  Future<void> learnCategory(String transactionId, String categoryId) => _db.transaction(() async {
    for (final row in await _dao.draftsOf(transactionId)) {
      final key = _merchantKey(row.payee);
      if (key != null) await _dao.remember(key, categoryId, _now);
    }
  });

  /// Looks Good on several ready items at once, such as one bank's or one
  /// shop's after an import (owner, 29 Nov 2026). With a [categoryId] they
  /// are all saved in it, and the shop remembers it. All are saved, or none,
  /// except one that may be the same payment as another: it stays, to ask.
  /// Returns the items saved, for one Undo.
  Future<List<String>> confirmAll(Iterable<String> ids, {String? categoryId}) => _db.transaction(() async {
    // Read once, before anything is saved: saving one must not change what
    // another one is.
    final before = await view();
    final family = await _familyAccounts();
    final saved = <String>[];
    final amounts = <int>{};
    for (final id in ids) {
      final row = await _unanswered(id);
      // One saved just now may be this one, told twice: it is asked about.
      if (!amounts.add(row.amountPaise) && (await _savedAlready([_item(row)])).isNotEmpty) continue;
      await _save(
        row,
        _asDetected(row, before, family, categoryId: categoryId),
        chosen: categoryId != null || row.categoryId != null,
      );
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

  /// The accounts and cards used for family.
  Future<Set<String>> _familyAccounts() async => {
    for (final account in await _accounts())
      if (account.forFamily) account.id,
  };

  /// The details Looks Good saves without a correction, when [row] is ready
  /// in [view]. Half of a pair is not one of its items. From one of the
  /// [family] accounts it is "Not my spending".
  static InboxExpense _asDetected(CaptureDraft row, InboxView view, Set<String> family, {String? categoryId}) {
    if (row.kind != InboxKind.spend.db) throw const InboxException(InboxFailure.notSpending);
    final item = view.items.where((item) => item.id == row.id).firstOrNull;
    if (item == null || item.state != InboxState.ready) throw const InboxException(InboxFailure.incomplete);
    return InboxExpense(
      amountPaise: item.amountPaise,
      method: item.method!,
      fundingAccountId: item.accountId!,
      categoryId: categoryId ?? item.categoryId ?? miscCategoryId,
      occurredAt: item.occurredAt,
      merchant: item.payee,
      channel: item.channel,
      notMine: family.contains(item.accountId),
    );
  }

  /// Add refund (30e and 30f): saves money back onto a card as a refund of
  /// the purchase [purchaseId], or, without one, only takes it off the
  /// card's bill ("Not in Loopd"). Returns its id.
  Future<String> confirmRefund(String id, {String? purchaseId}) => _db.transaction(() async {
    final row = await _pending(id);
    final item = _item(row);
    if (!item.isCardRefund) throw const InboxException(InboxFailure.notMoneyIn);
    if (purchaseId == null) {
      await _ledger.recordBillCredit(
        id: row.transactionId,
        cardId: item.accountId!,
        amountPaise: item.amountPaise,
        occurredAt: item.occurredAt,
      );
    } else {
      await _ledger.recordRefund(
        id: row.transactionId,
        originalId: purchaseId,
        amountPaise: item.amountPaise,
        method: PaymentMethod.creditCard,
        destinationAccountId: item.accountId!,
        occurredAt: item.occurredAt,
      );
    }
    await _confirmed(row, _now);
    return row.transactionId;
  });

  /// Undo after Looks Good, Add refund, Add to Lending or Record as repayment: what was
  /// saved is removed and the item waits again (under Lent, if it was there),
  /// with a new id for its next confirmation.
  Future<void> undoConfirm(String id) => _db.transaction(() async {
    final row = await _dao.getDraft(id) ?? (throw const InboxException(InboxFailure.notFound));
    if (row.status != 'confirmed') throw const InboxException(InboxFailure.alreadyHandled);
    await _ledger.delete(row.transactionId);
    await _dao.removeSource(id);
    await _reopenCopyOf(row);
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
    await _closeCopyOf(await _pending(id), status: status);
    await _dao.updateDraft(
      id,
      CaptureDraftsCompanion(status: Value(status), body: const Value(null), updatedAt: Value(_now)),
    );
  });

  /// Undo after Dismiss or Delete.
  Future<void> restore(String id) => _db.transaction(() async {
    final row = await _dao.getDraft(id) ?? (throw const InboxException(InboxFailure.notFound));
    if (row.status != 'dismissed' && row.status != 'deleted') throw const InboxException(InboxFailure.alreadyHandled);
    await _reopenCopyOf(row);
    await _dao.updateDraft(
      id,
      CaptureDraftsCompanion(status: const Value('pending'), settledWith: const Value(null), updatedAt: Value(_now)),
    );
  });

  // --- Pairs ---------------------------------------------------------------

  /// Dismisses [pair]: not spending. Whatever still waits is dismissed, and
  /// the arriving half is used up, so it never matches a later payment. All,
  /// or nothing. Returns the ids it dismissed, for its Undo.
  Future<List<String>> dismissPair(InboxPair pair) => _db.transaction(() async {
    await _unanswered(pair.out.id);
    final half = pair.into;
    if (half == null) {
      await dismiss(pair.out.id);
      return [pair.out.id];
    }
    final into = await _dao.getDraft(half.id) ?? (throw const InboxException(InboxFailure.notFound));
    final open = into.status == 'pending';
    if (!open && (into.status != 'dismissed' || into.settledWith != null)) {
      throw const InboxException(InboxFailure.alreadyHandled);
    }
    await dismiss(pair.out.id);
    if (open) await dismiss(into.id);
    await _dao.updateDraft(into.id, CaptureDraftsCompanion(settledWith: Value(pair.out.id)));
    return [pair.out.id, if (open) into.id];
  });

  /// Undo after dismissing a pair: only what [dismissed] names comes back,
  /// so a half dismissed earlier stays dismissed.
  Future<void> restorePair(InboxPair pair, List<String> dismissed) => _db.transaction(() async {
    for (final id in dismissed) {
      await restore(id);
    }
    final into = pair.into;
    if (into != null) await _dao.updateDraft(into.id, const CaptureDraftsCompanion(settledWith: Value(null)));
  });

  /// "It's a payment": the money out is an ordinary item again, whatever its
  /// name or amount matches, and is never asked about again.
  Future<void> keepAsPayment(InboxPair pair) => _db.transaction(() async {
    await _unanswered(pair.out.id);
    await _dao.addSplitPair(pair.out.id, pair.out.id, _now);
  });

  /// Undo after "It's a payment".
  Future<void> undoKeepAsPayment(InboxPair pair) => _dao.removeSplitPair(pair.out.id, pair.out.id);

  // --- Lent ----------------------------------------------------------------

  /// "I lent it", on a self transfer question: the money out stays in the
  /// inbox, marked as lent, until it is added to Lending. It is never
  /// spending, and nothing is written to the ledger (owner, 30 Nov 2026).
  Future<void> markLent(String id) => _db.transaction(() async {
    final row = await _unanswered(id);
    if (row.kind != InboxKind.spend.db) throw const InboxException(InboxFailure.notSpending);
    await _dao.updateDraft(id, CaptureDraftsCompanion(lentAt: Value(_now), updatedAt: Value(_now)));
  });

  /// "Not lent", and Undo after "I lent it": the item waits for an answer
  /// again.
  Future<void> unmarkLent(String id) => _db.transaction(() async {
    final row = await _pending(id);
    if (row.lentAt == null) throw const InboxException(InboxFailure.alreadyHandled);
    await _dao.updateDraft(id, CaptureDraftsCompanion(lentAt: const Value(null), updatedAt: Value(_now)));
  });

  /// Add to Lending (L6): saves money out as a loan, whether or not it was
  /// marked as lent. Only when the owner saves it. Returns the loan's id.
  Future<String> confirmLoan(
    String id, {
    required String person,
    required int amountPaise,
    required String fromAccountId,
    required DateTime occurredAt,
    String? about,
    String? note,
  }) => _db.transaction(() async {
    final row = await _pending(id);
    if (row.kind != InboxKind.spend.db) throw const InboxException(InboxFailure.notSpending);
    await _ledger.recordLoan(
      id: row.transactionId,
      person: person,
      amountPaise: amountPaise,
      fromAccountId: fromAccountId,
      occurredAt: occurredAt,
      method: _item(row).method,
      about: about,
      note: note,
    );
    await _confirmed(row, _now);
    return row.transactionId;
  });

  /// Record as repayment (L3): saves money in as what [personId] paid back.
  /// The match is only ever suggested; the owner saves it. Returns its id.
  Future<String> confirmRepayment(
    String id, {
    required String personId,
    required int amountPaise,
    required String toAccountId,
    required DateTime occurredAt,
    String? loanId,
    String? note,
  }) => _db.transaction(() async {
    final row = await _pending(id);
    if (row.kind != InboxKind.moneyIn.db) throw const InboxException(InboxFailure.notMoneyIn);
    await _ledger.recordRepayment(
      id: row.transactionId,
      personId: personId,
      amountPaise: amountPaise,
      toAccountId: toAccountId,
      occurredAt: occurredAt,
      method: _item(row).method,
      loanId: loanId,
      note: note,
    );
    await _confirmed(row, _now);
    return row.transactionId;
  });

  /// I borrowed it (round 48, DU5): saves money in as money borrowed from
  /// [person]. Only when the owner saves it. Returns its id.
  Future<String> confirmBorrow(
    String id, {
    required String person,
    required int amountPaise,
    required String intoAccountId,
    required DateTime occurredAt,
    String? about,
    String? note,
  }) => _db.transaction(() async {
    final row = await _pending(id);
    if (row.kind != InboxKind.moneyIn.db) throw const InboxException(InboxFailure.notMoneyIn);
    await _ledger.recordBorrow(
      id: row.transactionId,
      person: person,
      amountPaise: amountPaise,
      intoAccountId: intoAccountId,
      occurredAt: occurredAt,
      method: _item(row).method,
      about: about,
      note: note,
    );
    await _confirmed(row, _now);
    return row.transactionId;
  });

  /// Paying back (round 48, DU5): saves money out as money the owner paid
  /// back to [personId]. Only when the owner saves it. Returns its id.
  Future<String> confirmPayBack(
    String id, {
    required String personId,
    required int amountPaise,
    required String fromAccountId,
    required DateTime occurredAt,
    String? debtId,
    String? note,
  }) => _db.transaction(() async {
    final row = await _pending(id);
    if (row.kind != InboxKind.spend.db) throw const InboxException(InboxFailure.notSpending);
    await _ledger.recordPayBack(
      id: row.transactionId,
      personId: personId,
      amountPaise: amountPaise,
      fromAccountId: fromAccountId,
      occurredAt: occurredAt,
      method: _item(row).method,
      debtId: debtId,
      note: note,
    );
    await _confirmed(row, _now);
    return row.transactionId;
  });

  // --- Not a payment --------------------------------------------------------

  /// What ignoring messages like [id] would cover; null when its text is
  /// gone or its sender is not known, because the pattern needs both.
  Future<IgnorePreview?> previewIgnore(String id) async {
    final row = await _unanswered(id);
    final (body, pattern) = (row.body, _patternOf(row));
    if (body == null || pattern == null) return null;
    final alike = await _alike(pattern);
    return IgnorePreview(parts: smsPattern(body), others: alike.length - 1);
  }

  /// "Not a payment · ignore messages like this": takes [id] and every
  /// waiting message like it out of the inbox, and skips such messages from
  /// now on. All, or nothing.
  Future<IgnoredMessages> ignoreLike(String id) => _db.transaction(() async {
    final pattern = _patternOf(await _unanswered(id));
    if (pattern == null) throw const InboxException(InboxFailure.incomplete);
    final isNew = !await _dao.isIgnored(pattern);
    if (isNew) await _dao.addIgnored(pattern, _now);
    final ids = [for (final row in await _alike(pattern)) row.id];
    for (final id in ids) {
      // Deleted, not dismissed: what is not a payment is never half of one.
      await deleteItem(id);
    }
    _log.info('ignored items=${ids.length}');
    return IgnoredMessages(pattern: pattern, itemIds: ids, isNew: isNew);
  });

  /// Undo after ignoring: they wait again, and such messages are read again.
  Future<void> undoIgnore(IgnoredMessages ignored) => _db.transaction(() async {
    if (ignored.isNew) await _dao.removeIgnored(ignored.pattern);
    for (final id in ignored.itemIds) {
      await restore(id);
    }
  });

  static String? _patternOf(CaptureDraft row) {
    final (sender, body) = (row.senderCode, row.body);
    return sender == null || body == null ? null : smsPatternIdentity(sender, body);
  }

  Future<List<CaptureDraft>> _alike(String pattern) async {
    final copies = await _billCopies();
    return [
      for (final row in await _dao.pending())
        // What the owner said they lent is kept. A copy goes with its bill.
        if (row.lentAt == null && !copies.containsKey(row.id) && _patternOf(row) == pattern) row,
    ];
  }

  Future<CaptureDraft> _pending(String id) async {
    final row = await _dao.getDraft(id) ?? (throw const InboxException(InboxFailure.notFound));
    if (row.status != 'pending') throw const InboxException(InboxFailure.alreadyHandled);
    return row;
  }

  /// A waiting item the owner has not said they lent. A screen can still
  /// show one after that, and must not save it as spending.
  Future<CaptureDraft> _unanswered(String id) async {
    final row = await _pending(id);
    if (row.lentAt != null) throw const InboxException(InboxFailure.alreadyHandled);
    return row;
  }

  /// Whether a saved account can be the one [row] is about, though none was
  /// chosen.
  static bool _maybeSaved(CaptureDraft row, List<LedgerAccount> accounts) {
    final (sender, digits) = (row.senderCode, row.last4);
    if (row.accountId != null || sender == null || digits == null) return false;
    return _fitting(digits, _ofBank(sender, _methodOfRow(row), accounts)).isNotEmpty;
  }

  /// [accounts] are the saved ones; only a waiting item needs them.
  static InboxItem _item(CaptureDraft row, [List<LedgerAccount> accounts = const []]) => InboxItem(
    id: row.id,
    kind: InboxKind.fromDb(row.kind),
    amountPaise: row.amountPaise,
    occurredAt: DateTime.fromMillisecondsSinceEpoch(row.occurredAt),
    receivedAt: DateTime.fromMillisecondsSinceEpoch(row.receivedAt),
    transactionId: row.transactionId,
    senderCode: row.senderCode,
    method: row.method == null ? null : PaymentMethod.fromDb(row.method!),
    // Only how an expense was paid may reach the ledger.
    channel: row.channel == billAppChannel ? null : row.channel,
    isFromBillApp: row.channel == billAppChannel,
    last4: row.last4,
    payee: row.payee,
    toPerson: row.toPerson,
    accountId: row.accountId,
    categoryId: row.categoryId,
    batch: row.batch,
    body: row.body,
    reference: row.reference,
    maybeSaved: _maybeSaved(row, accounts),
    isDismissed: row.status == 'dismissed',
    isLent: row.lentAt != null,
    isPasted: row.source == 'paste',
    isEmail: row.source == 'email',
    isBillAdjustment: row.source == 'bill',
  );
}

/// The identity of the card bill adjustment for one bill (B5).
String billAdjustmentIdentity(String accountId, DateTime billingDate) =>
    'bill:$accountId:${billingDate.year}-${billingDate.month.toString().padLeft(2, '0')}-${billingDate.day.toString().padLeft(2, '0')}';

/// What was read from one message, before it is kept.
class _Found {
  const _Found({
    required this.parsed,
    required this.sender,
    required this.identity,
    required this.body,
    required this.receivedAt,
    required this.account,
    required this.method,
    required this.categoryId,
    required this.isPasted,
    this.isEmail = false,
  });

  final ParsedSms parsed;

  /// The code of the bank it is about; null when a pasted one names none.
  final String? sender;
  final String identity;
  final String body;
  final DateTime receivedAt;
  final LedgerAccount? account;
  final PaymentMethod? method;
  final String? categoryId;
  final bool isPasted;
  final bool isEmail;

  String? get channel => parsed.method == SmsMethod.card ? parsed.channel : null;

  /// Where it came from, as the inbox stores it.
  String get source => isPasted
      ? 'paste'
      : isEmail
      ? 'email'
      : 'sms';

  InboxKind get kind => switch (parsed.kind) {
    SmsKind.spend => InboxKind.spend,
    SmsKind.moneyIn => InboxKind.moneyIn,
    SmsKind.atm => InboxKind.atm,
    SmsKind.cardPayment => InboxKind.cardPayment,
  };
}

/// The capture inbox, shared by the Review Inbox, Today and the SMS scan.
@Riverpod(keepAlive: true)
CaptureInboxEngine captureInboxEngine(Ref ref) =>
    CaptureInboxEngine(ref.watch(appDatabaseProvider), ref.watch(ledgerEngineProvider));

/// What waits in the Review Inbox, as it changes.
@riverpod
Stream<InboxView> inboxView(Ref ref) => ref.watch(captureInboxEngineProvider).watchView();

/// Money in that may be someone paying back, as either side changes. Empty
/// until both are read.
@riverpod
List<RepaymentMatch> repaymentMatches(Ref ref) {
  final view = ref.watch(inboxViewProvider).value;
  final lending = ref.watch(lendingReportProvider).value;
  return view == null || lending == null ? const [] : matchRepayments(view.items, lending);
}

/// Money in that asks "Is this lending?", as it changes: what no Money back
/// card already asks about (owner, 6 Dec 2026).
@riverpod
List<InboxItem> lendingQuestions(Ref ref) {
  final view = ref.watch(inboxViewProvider).value;
  if (view == null) return const [];
  return matchLendingQuestions(
    view.items,
    ref.watch(repaymentMatchesProvider),
    ownName: ref.watch(profileNameProvider),
  );
}
