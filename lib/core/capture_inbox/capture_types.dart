import '../ledger/ledger_types.dart';

/// What a detected item is about (proposal section 5).
enum InboxKind {
  /// Spending: the only kind that can become an expense.
  spend('spend'),

  /// Money received, such as salary. Not spending.
  moneyIn('money_in'),

  /// Cash taken out at an ATM. Not spending.
  atm('atm'),

  /// A credit card bill paid. Not spending.
  cardPayment('card_payment');

  const InboxKind(this.db);

  final String db;

  static InboxKind fromDb(String value) => values.firstWhere((kind) => kind.db == value);
}

/// How an item shows in the Review Inbox (mockup `ReviewImport.dc.html`).
enum InboxState {
  /// Everything is known: one tap on Looks Good saves it.
  ready,

  /// Something is missing or unclear: one orange Review button (CLAUDE.md:
  /// no half-filled pickers).
  needsLook,

  /// Not spending: dismiss it, or correct it into an expense.
  notSpending,
}

/// Why an item needs a look, for the line under its name.
enum LookReason {
  /// The message does not say whether it was UPI or a card.
  unknownMethod,

  /// Its last four digits match no saved account or card.
  unknownAccount,

  /// The money went to a person: a loan or an expense?
  toPerson,
}

/// One item in the Review Inbox, or one dealt with already.
class InboxItem {
  const InboxItem({
    required this.id,
    required this.kind,
    required this.amountPaise,
    required this.occurredAt,
    required this.receivedAt,
    required this.transactionId,
    this.senderCode,
    this.method,
    this.channel,
    this.last4,
    this.payee,
    this.toPerson = false,
    this.accountId,
    this.categoryId,
    this.batch,
    this.body,
  });

  final String id;
  final InboxKind kind;
  final int amountPaise;

  /// Local time.
  final DateTime occurredAt;
  final DateTime receivedAt;

  /// The id its transaction gets when it is confirmed (ADR 0007).
  final String transactionId;

  /// The six-letter code it was sent from, such as YESBNK.
  final String? senderCode;

  /// How it was paid; null when the message does not say.
  final PaymentMethod? method;
  final String? channel;
  final String? last4;

  /// The shop or person as the message wrote it.
  final String? payee;
  final bool toPerson;

  /// The saved bank account or card it matched; null when none fits.
  final String? accountId;

  /// The category remembered for this shop.
  final String? categoryId;
  final String? batch;

  /// The message, while the item waits; null once it was confirmed or
  /// dismissed (owner, 21 Nov 2026).
  final String? body;

  /// Why it needs a look, most important first; empty when it is ready.
  List<LookReason> get reasons => [
    if (kind == InboxKind.spend && toPerson) LookReason.toPerson,
    if (kind == InboxKind.spend && method == null) LookReason.unknownMethod,
    if (kind == InboxKind.spend && method != null && accountId == null) LookReason.unknownAccount,
  ];

  InboxState get state {
    if (kind != InboxKind.spend) return InboxState.notSpending;
    return reasons.isEmpty ? InboxState.ready : InboxState.needsLook;
  }
}

/// The details an item is saved with: what it was detected with, changed in
/// Review where the owner changed them.
class InboxExpense {
  const InboxExpense({
    required this.amountPaise,
    required this.method,
    required this.fundingAccountId,
    required this.categoryId,
    required this.occurredAt,
    this.merchant,
    this.note,
    this.channel,
  });

  final int amountPaise;
  final PaymentMethod method;
  final String fundingAccountId;
  final String categoryId;
  final DateTime occurredAt;
  final String? merchant;
  final String? note;
  final String? channel;
}

/// One message to read, from the SMS inbox or pasted in.
class IncomingSms {
  const IncomingSms({required this.address, required this.body, required this.receivedAt});

  final String address;
  final String body;
  final DateTime receivedAt;
}

/// What reading a set of messages found.
class IngestReport {
  const IngestReport({this.read = 0, this.added = 0, this.matched = 0, this.skipped = 0});

  /// Messages looked at.
  final int read;

  /// New items in the Review Inbox.
  final int added;

  /// Payments already typed in by hand: the message was attached to them.
  final int matched;

  /// Not transactions, or already kept.
  final int skipped;

  IngestReport operator +(IngestReport other) => IngestReport(
    read: read + other.read,
    added: added + other.added,
    matched: matched + other.matched,
    skipped: skipped + other.skipped,
  );
}

/// Why an inbox action could not be done.
enum InboxFailure {
  /// The item no longer exists.
  notFound,

  /// It was confirmed, dismissed or deleted already.
  alreadyHandled,

  /// Only spending can become an expense.
  notSpending,

  /// It needs a look first: Looks Good needs the method and the account.
  incomplete,
}

class InboxException implements Exception {
  const InboxException(this.failure);

  final InboxFailure failure;

  @override
  String toString() => 'InboxException(${failure.name})';
}
