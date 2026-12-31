import 'package:sms_parser/sms_parser.dart' show SmsPatternPart;

import '../ledger/ledger_types.dart';
import '../shows/show_types.dart';
import 'own_name.dart';
import 'ticket_types.dart';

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
  /// It may be one half of a transfer or a card bill, but more than one
  /// message could be the other half (owner, 30 Nov 2026).
  maybeTransfer,

  /// The message does not say whether it was UPI or a card.
  unknownMethod,

  /// Its last digits match no saved account or card, or more than one.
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
    this.isFromBillApp = false,
    this.last4,
    this.payee,
    this.toPerson = false,
    this.accountId,
    this.categoryId,
    this.batch,
    this.body,
    this.reference,
    this.maybeTransfer = false,
    this.maybeSaved = false,
    this.isDismissed = false,
    this.isLent = false,
    this.isPasted = false,
    this.isEmail = false,
    this.isBillAdjustment = false,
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

  /// A card bill told by the app that paid it, such as Kiwi, and not by the
  /// card: it can be the same bill as the card's own message.
  final bool isFromBillApp;

  /// The last digits the message shows: four, or only two or three.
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

  /// The bank's reference number, to tell the halves of a transfer.
  final String? reference;

  /// Set by pairing: see [LookReason.maybeTransfer].
  final bool maybeTransfer;

  /// No account was chosen, but a saved one can end in [last4]: the message
  /// shows too few digits to be sure (owner, 1 Dec 2026).
  final bool maybeSaved;

  /// Dismissed already. Only ever the arriving half of a pair.
  final bool isDismissed;

  /// The owner said "I lent it": never spending. It waits to be added to
  /// Lending.
  final bool isLent;

  /// The owner pasted or shared it; it did not come from the SMS inbox.
  final bool isPasted;

  /// A bank alert email (Phase 6).
  final bool isEmail;

  /// A card bill paid more than its expenses (B5): Loopd made it, and its
  /// [body] says why. Looks Good saves it as a spend on that card.
  final bool isBillAdjustment;

  /// Money back onto a saved card (30e): a refund to add, not only to
  /// dismiss.
  bool get isCardRefund => kind == InboxKind.moneyIn && method == PaymentMethod.creditCard && accountId != null;

  InboxItem asMaybeTransfer() => InboxItem(
    id: id,
    kind: kind,
    amountPaise: amountPaise,
    occurredAt: occurredAt,
    receivedAt: receivedAt,
    transactionId: transactionId,
    senderCode: senderCode,
    method: method,
    channel: channel,
    isFromBillApp: isFromBillApp,
    last4: last4,
    payee: payee,
    toPerson: toPerson,
    accountId: accountId,
    categoryId: categoryId,
    batch: batch,
    body: body,
    reference: reference,
    maybeTransfer: true,
    maybeSaved: maybeSaved,
    isDismissed: isDismissed,
    isLent: isLent,
    isPasted: isPasted,
    isEmail: isEmail,
    isBillAdjustment: isBillAdjustment,
  );

  /// Why it needs a look, most important first; empty when it is ready.
  List<LookReason> get reasons => [
    if (kind == InboxKind.spend && maybeTransfer) LookReason.maybeTransfer,
    if (kind == InboxKind.spend && toPerson) LookReason.toPerson,
    if (kind == InboxKind.spend && method == null) LookReason.unknownMethod,
    if (kind == InboxKind.spend && method != null && accountId == null) LookReason.unknownAccount,
  ];

  InboxState get state {
    if (kind != InboxKind.spend) return InboxState.notSpending;
    return reasons.isEmpty ? InboxState.ready : InboxState.needsLook;
  }
}

/// What a pair is about. Neither is spending.
enum PairKind { cardBill, transfer }

/// Why something is shown as a self transfer or a card bill, the strongest
/// first.
enum PairEvidence {
  /// Both have the same bank reference number.
  sameReference,

  /// The bank says it paid a card bill, and the card says it was received.
  bothSides,

  /// The bank says it paid a card bill, but no card said it was received, so
  /// the owner is asked which card (owner, 30 Nov 2026).
  bankSays,

  /// It was sent to the owner's own name. Another person can share the name,
  /// so the owner always confirms (owner, 30 Nov 2026).
  yourName,

  /// Only the amount and the days match. A payment and money from a friend
  /// can look the same, so the owner decides (owner, 30 Nov 2026).
  sameAmount,
}

/// A self transfer or a card bill (ADR 0007): usually two messages shown as
/// one card. It is never saved as spending with one tap, and never part of
/// Looks Good all.
class InboxPair {
  const InboxPair({
    required this.out,
    required this.into,
    required this.kind,
    required this.evidence,
    this.nameMatch = NameMatch.none,
  });

  /// The message about the money leaving.
  final InboxItem out;

  /// The message about it arriving. Null when only the first one came: some
  /// banks name who was paid but not the account, or say card bill but not
  /// which card. Then the owner is asked where it went.
  final InboxItem? into;
  final PairKind kind;
  final PairEvidence evidence;

  /// How much of the owner's name [out] has.
  final NameMatch nameMatch;

  /// Whether no message says where the money went, so the owner must pick
  /// one of their own accounts or cards before saying yes.
  bool get asksWhere => into == null;

  bool get isSure => evidence == PairEvidence.sameReference || evidence == PairEvidence.bothSides;

  DateTime get newest {
    final arrived = into?.occurredAt;
    return arrived != null && arrived.isAfter(out.occurredAt) ? arrived : out.occurredAt;
  }
}

/// A self transfer Loopd closed by itself, because there is no doubt about it
/// (owner, 31 Dec 2026): never spending, and only a line in the inbox.
class OwnTransfer {
  const OwnTransfer({
    required this.id,
    required this.amountPaise,
    required this.at,
    required this.fromId,
    required this.toId,
  });

  /// The item about the money leaving.
  final String id;
  final int amountPaise;
  final DateTime at;

  /// The account it left; null when none of the saved ones fits.
  final String? fromId;
  final String toId;
}

/// A message about a payment that may be saved already (mockup 26e): the
/// bank's debit after a SIP's own confirmation, or after Paid in the Agenda.
/// It is never saved with one tap.
class SamePayment {
  const SamePayment(this.item, this.saved);

  final InboxItem item;
  final SpendingEntry saved;
}

/// Everything waiting in the Review Inbox: single items, and pairs shown as
/// one card each, and what the owner said they lent. A message is in one of
/// them only.
class InboxView {
  const InboxView({
    this.items = const [],
    this.pairs = const [],
    this.same = const [],
    this.lent = const [],
    this.tickets = const [],
    this.shows = const [],
    this.refunds = const {},
    this.ownTransfers = const [],
  });

  /// Newest first.
  final List<InboxItem> items;
  final List<InboxPair> pairs;

  /// Asked "Is this the same payment?", newest first.
  final List<SamePayment> same;

  /// Answered with "I lent it", newest first. They stay in the Review Inbox
  /// until they are added to Lending, but they are never counted as New and
  /// never on Today.
  final List<InboxItem> lent;

  /// Ticket SMS, newest first: the Tickets section (mockup T4).
  final List<TicketDraft> tickets;

  /// Show tickets from BookMyShow's emails, newest first (29c).
  final List<ShowTicket> shows;

  /// For a refund in [items], by its id: the one purchase on its card with
  /// the same amount (30e). One with none, or with more, is not here.
  final Map<String, SpendingEntry> refunds;

  /// Closed without asking in the last days, newest first. They wait for
  /// nothing, so they are never counted.
  final List<OwnTransfer> ownTransfers;

  /// How many cards wait for an answer.
  int get count => items.length + pairs.length + same.length + tickets.length + shows.length;

  bool get isEmpty => count == 0;

  /// Without card bill adjustments: Today shows those on the bill's own
  /// card (B5), so its payments to confirm leave them out.
  InboxView withoutBillAdjustments() => InboxView(
    items: [
      for (final item in items)
        if (!item.isBillAdjustment) item,
    ],
    pairs: pairs,
    same: same,
    lent: lent,
    tickets: tickets,
    shows: shows,
    refunds: refunds,
  );
}

/// What "Not a payment · ignore messages like this" would do (screen S10).
class IgnorePreview {
  const IgnorePreview({required this.parts, required this.others});

  /// The message, split into its words and what may differ.
  final List<SmsPatternPart> parts;

  /// How many other waiting messages are like it.
  final int others;
}

/// What ignoring did, for its Undo.
class IgnoredMessages {
  const IgnoredMessages({required this.pattern, required this.itemIds, required this.isNew});

  /// The pattern's identity; its words are not kept.
  final String pattern;
  final List<String> itemIds;

  /// Whether this added the pattern, so Undo removes only what it added.
  final bool isNew;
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
    this.notMine = false,
  });

  final int amountPaise;
  final PaymentMethod method;
  final String fundingAccountId;
  final String categoryId;
  final DateTime occurredAt;
  final String? merchant;
  final String? note;
  final String? channel;

  /// "Not my spending"; never with a split.
  final bool notMine;
}

/// One message to read from the SMS inbox.
class IncomingSms {
  const IncomingSms({required this.address, required this.body, required this.receivedAt});

  final String address;
  final String body;
  final DateTime receivedAt;
}

/// A bank alert email (Phase 6):
/// sent to [address], a saved alert email.
class IncomingEmail {
  const IncomingEmail({required this.address, required this.text, required this.postedAt, this.sender});

  /// The alert email it was sent to, in lower case.
  final String address;

  /// The email's text.
  final String text;

  /// When the mail app showed it.
  final DateTime postedAt;

  /// The sender's name, such as "YES BANK Alerts".
  final String? sender;
}

/// What a pasted message holds. Reading it saves nothing.
enum PasteStatus {
  /// Not a payment, or not one whole message.
  none,

  /// Loopd has this message already, by SMS or pasted.
  already,

  /// A payment, or money that is not spending.
  found,
}

class PastedMessage {
  const PastedMessage(this.status, [this.item]);

  final PasteStatus status;

  /// What was found, to show before it is added; its ids are empty. Only
  /// with [PasteStatus.found].
  final InboxItem? item;
}

/// What adding a pasted message did.
enum PasteOutcome {
  none,
  already,

  /// It waits in the Review Inbox.
  added,

  /// The expense was typed in by hand already: the message was attached.
  matched,
}

/// What reading a set of messages found.
class IngestReport {
  const IngestReport({this.read = 0, this.added = 0, this.matched = 0, this.skipped = 0, this.shows = 0});

  /// Messages looked at.
  final int read;

  /// New items in the Review Inbox.
  final int added;

  /// Payments already typed in by hand: the message was attached to them.
  final int matched;

  /// Not transactions, or already kept.
  final int skipped;

  /// New show tickets in the Review Inbox. They are not payments, so they
  /// are not in [added].
  final int shows;

  IngestReport operator +(IngestReport other) => IngestReport(
    read: read + other.read,
    added: added + other.added,
    matched: matched + other.matched,
    skipped: skipped + other.skipped,
    shows: shows + other.shows,
  );
}

/// Why an inbox action could not be done.
enum InboxFailure {
  /// The item no longer exists.
  notFound,

  /// It was confirmed, dismissed or deleted already.
  alreadyHandled,

  /// Only spending can become an expense or a loan.
  notSpending,

  /// Only money in can become a repayment.
  notMoneyIn,

  /// It needs a look first: Looks Good needs the method and the account.
  incomplete,
}

class InboxException implements Exception {
  const InboxException(this.failure);

  final InboxFailure failure;

  @override
  String toString() => 'InboxException(${failure.name})';
}
