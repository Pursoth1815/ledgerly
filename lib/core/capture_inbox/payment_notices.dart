import '../ledger/banks.dart';
import '../ledger/ledger_defaults.dart';
import '../ledger/ledger_types.dart';
import '../ledger/rupees.dart';
import '../platform/platform_api.g.dart';
import 'capture_types.dart';

/// The question an unclear item asks, in the Review Inbox and in its
/// notification.
String lookQuestion(InboxItem item, LookReason reason) => switch (reason) {
  LookReason.maybeTransfer => 'A payment, or a self transfer?',
  LookReason.toPerson => 'Sent to a person · loan or expense?',
  LookReason.unknownMethod =>
    'UPI or card? The ${item.isPasted
        ? 'message'
        : item.isEmail
        ? 'email'
        : 'SMS'} doesn’t say',
  // It may be saved: the message does not say enough to match it.
  LookReason.unknownAccount
      when item.maybeSaved ||
          item.last4 == null ||
          (item.isPasted && (item.senderCode == null || item.last4?.length != 4)) =>
    item.method == PaymentMethod.creditCard ? 'Which card was it?' : 'Which account was it?',
  LookReason.unknownAccount =>
    item.method == PaymentMethod.creditCard
        ? 'Card ••${item.last4 ?? '????'} isn’t saved · add it?'
        : 'Account ••${item.last4 ?? '????'} isn’t saved · add it?',
};

/// A notification and the inbox items it is about: one, or the two messages
/// of a self transfer or card bill.
class InboxNotice {
  const InboxNotice(this.notice, this.itemIds);

  final PaymentNotice notice;
  final Set<String> itemIds;
}

/// What each thing waiting in [view] says as a notification (screens N1 to
/// N5; owner, 30 Nov 2026). What was lent has none.
///
/// A payment is ready (green) only when its shop's category is known. Misc
/// does not count: it is also what a payment is saved as when no category
/// was chosen. Every title starts with the amount.
List<InboxNotice> noticesOf(
  InboxView view, {
  required Map<String, LedgerAccount> accounts,
  required Map<String, LedgerCategory> categories,
}) => [
  for (final item in view.items) _ofItem(item, accounts, categories, refundFor: view.refunds[item.id]),
  for (final pair in view.pairs) _ofPair(pair, accounts),
  for (final same in view.same)
    _notice(
      [same.item],
      NoticeTone.review,
      '${formatRupees(same.item.amountPaise)} · ${same.item.payee ?? 'Payment'}',
      _account(same.item, accounts),
      'Same payment? You saved this amount already',
    ),
];

InboxNotice _ofItem(
  InboxItem item,
  Map<String, LedgerAccount> accounts,
  Map<String, LedgerCategory> categories, {
  SpendingEntry? refundFor,
}) {
  final where = _account(item, accounts);
  final amount = formatRupees(item.amountPaise);
  InboxNotice notice(NoticeTone tone, String name, String text, String status) =>
      _notice([item], tone, '$amount · $name', text, status);
  switch (item.kind) {
    // A refund to add: Review opens Add refund, with its purchase chosen.
    case InboxKind.moneyIn when item.isCardRefund:
      final shop = refundFor == null ? null : refundFor.merchant ?? categories[refundFor.categoryId]?.name;
      return notice(NoticeTone.review, 'Refund', where, shop == null ? 'Which purchase was it?' : 'Refund for $shop?');
    case InboxKind.moneyIn:
      return notice(
        NoticeTone.moneyIn,
        item.method == PaymentMethod.creditCard ? 'Refund' : 'Money received',
        where,
        _notSpending,
      );
    case InboxKind.atm:
      return notice(NoticeTone.cash, 'ATM cash', where, _notSpending);
    case InboxKind.cardPayment:
      return notice(NoticeTone.cardBill, 'Card bill paid', where, _notSpending);
    case InboxKind.spend when item.isBillAdjustment:
      // B6: a card bill paid more than its expenses. Review or Dismiss.
      final card = accounts[item.accountId]?.nickname ?? 'Card';
      return _notice(
        [item],
        NoticeTone.review,
        '$card bill paid: $amount more than your expenses',
        item.body ?? where,
        'Check your bill for GST, a fee or a missed expense.',
        answer: NoticeAction.dismiss,
      );
    case InboxKind.spend:
      final shop = item.payee ?? 'Payment';
      final method = switch (item.method?.shownAs) {
        PaymentMethod.creditCard => 'Credit Card',
        PaymentMethod.upi => 'UPI',
        _ => null,
      };
      final text = [where, ?method].join(' · ');
      if (item.state != InboxState.ready) {
        return notice(NoticeTone.review, shop, text, lookQuestion(item, item.reasons.first));
      }
      final category = item.categoryId == miscCategoryId ? null : categories[item.categoryId];
      if (category != null) return notice(NoticeTone.ready, shop, text, category.name);
      final isNew = item.payee != null && item.categoryId == null;
      return notice(NoticeTone.review, shop, text, isNew ? 'New shop · pick a category' : 'Pick a category');
  }
}

InboxNotice _ofPair(InboxPair pair, Map<String, LedgerAccount> accounts) {
  final bill = pair.kind == PairKind.cardBill;
  final into = pair.into;
  final what = bill
      ? (pair.isSure ? 'Card bill paid' : 'Card bill?')
      : (pair.isSure ? 'Self transfer' : 'Self transfer?');
  final from = _account(pair.out, accounts, short: into != null || !bill);
  final to = into != null ? _account(into, accounts, short: true) : (bill ? null : pair.out.payee);
  // "Is this you?" can be answered Yes from the notification, with no bank
  // picked: the pick is never saved (owner, 3 Dec 2026). An amount alone may
  // be a real payment, so that one is answered in Loopd.
  final yes = !bill && pair.evidence == PairEvidence.yourName;
  return _notice(
    [pair.out, ?into],
    !pair.isSure
        ? NoticeTone.review
        : bill
        ? NoticeTone.cardBill
        : NoticeTone.transfer,
    '${formatRupees(pair.out.amountPaise)} · $what',
    [from, ?to].join(' → '),
    switch (pair.evidence) {
      PairEvidence.sameReference || PairEvidence.bothSides => _notSpending,
      PairEvidence.bankSays => 'Which card?',
      PairEvidence.yourName => 'Is this you?',
      PairEvidence.sameAmount => bill ? 'A card bill, or a payment?' : 'A self transfer, or a payment?',
    },
    answer: yes ? NoticeAction.selfTransfer : null,
  );
}

const _notSpending = 'Not spending';

/// "Kiwi ••4417", or the bank the message came from when the account is not
/// saved. [short] leaves the digits out, for a route.
String _account(InboxItem item, Map<String, LedgerAccount> accounts, {bool short = false}) {
  final account = accounts[item.accountId];
  final sender = item.senderCode;
  final name = account?.nickname ?? (sender == null ? null : bankOfCode(bankCodeOfSender(sender))?.name ?? sender);
  final last4 = account?.last4 ?? item.last4;
  return [name ?? 'Account', if (!short && last4 != null) '••$last4'].join(' ');
}

InboxNotice _notice(
  List<InboxItem> items,
  NoticeTone tone,
  String title,
  String text,
  String status, {
  NoticeAction? answer,
}) {
  final at = items.map((i) => i.receivedAt.millisecondsSinceEpoch).reduce((a, b) => a > b ? a : b);
  return InboxNotice(
    PaymentNotice(
      id: items.first.id,
      version: _version([
        tone.name,
        ?answer?.name,
        title,
        text,
        status,
        // What a button would act on, even where the words stay the same.
        for (final item in items) ...[
          item.id,
          item.amountPaise,
          item.occurredAt.millisecondsSinceEpoch,
          item.accountId,
          item.method?.db,
          item.categoryId,
        ],
      ]),
      tone: tone,
      title: title,
      text: text,
      status: status,
      at: at,
      answer: answer,
    ),
    {for (final item in items) item.id},
  );
}

/// A short code for [parts] (32-bit FNV-1a twice, over different starts).
/// The same on every run, and the words cannot be read back from it.
String _version(List<Object?> parts) {
  final text = parts.map((part) => '$part').join('\u0000');
  String hash(int start) {
    var value = start;
    for (final unit in text.codeUnits) {
      value = ((value ^ unit) * 0x01000193) & 0xffffffff;
    }
    return value.toRadixString(16).padLeft(8, '0');
  }

  return hash(0x811c9dc5) + hash(0x1b873593);
}
