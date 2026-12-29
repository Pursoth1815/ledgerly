import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/payment_notices.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/features/review/presentation/review_look.dart';

InboxItem item(
  String id, {
  String sender = 'YESBNK',
  InboxKind kind = InboxKind.spend,
  PaymentMethod? method = PaymentMethod.creditCard,
  String? account = 'kiwi',
  bool toPerson = false,
  String? payee = 'SHOP',
  int day = 10,
  int paise = 10000,
}) => InboxItem(
  id: id,
  kind: kind,
  amountPaise: paise,
  occurredAt: DateTime(2026, 11, day, 10),
  receivedAt: DateTime(2026, 11, day, 10),
  transactionId: 't$id',
  senderCode: sender,
  method: method,
  last4: '9021',
  payee: payee,
  toPerson: toPerson,
  accountId: account,
);

void main() {
  test('groups by bank, the biggest first, unclear ones first inside', () {
    final groups = groupByBank([
      item('a', day: 14),
      item('b', account: null, day: 1),
      item('c', sender: 'FEDBNK', method: PaymentMethod.upi),
      item('d', kind: InboxKind.atm, day: 5),
    ]);
    expect(groups.map((g) => g.name), ['YES BANK', 'Federal Bank']);
    expect(groups.first.items.map((i) => i.id), ['b', 'd', 'a']);
    expect(groups.first.needsLook, isTrue);
    expect(groups.last.needsLook, isFalse);
    expect(groups.first.shortName, 'YES');
    expect(groups.last.shortName, 'Federal');
  });

  test('a card division sorts with its bank', () {
    final groups = groupByBank([item('a', sender: 'SBICRD'), item('b', sender: 'SBIINB')]);
    expect(groups, hasLength(1));
    expect(groups.single.shortName, 'SBI');
  });

  test('the line under a row says why it needs a look', () {
    expect(itemLine(item('a', account: null)), 'Card ••9021 isn’t saved · add it?');
    expect(itemLine(item('a', method: null, account: null)), 'UPI or card? The SMS doesn’t say');
    expect(itemLine(item('a', toPerson: true)), 'Sent to a person · loan or expense?');
    expect(itemLine(item('a', kind: InboxKind.atm)), 'cash taken out, not spending');
  });

  test('a ready row shows the day, the category and the account', () {
    const kiwi = LedgerAccount(id: 'kiwi', kind: AccountKind.creditCard, nickname: 'Kiwi', isDefault: false);
    expect(itemLine(item('a'), account: kiwi, categoryName: 'Travel'), '10 Nov · Travel · Kiwi');
    expect(itemLine(item('a')), '10 Nov · Misc');
  });

  test('a pasted one says so, and is never shown under SMS', () {
    final pasted = InboxItem(
      id: 'p',
      kind: InboxKind.spend,
      amountPaise: 100,
      occurredAt: DateTime(2026, 11, 10),
      receivedAt: DateTime(2026, 11, 10),
      transactionId: 't',
      method: PaymentMethod.upi,
      last4: '2210',
      isPasted: true,
    );
    expect(foundIn(pasted), 'From your message');
    expect(foundIn(item('a')), 'Detected from SMS');
    expect(groupByBank([pasted]).single.name, 'Pasted');
    // It may well be saved, so it never says it isn't.
    expect(lookQuestion(pasted, LookReason.unknownAccount), 'Which account was it?');
    expect(lookQuestion(item('a'), LookReason.unknownAccount), contains('isn’t saved'));
  });

  test('titles for what is not a shop', () {
    expect(itemTitle(item('a', kind: InboxKind.atm)), 'ATM withdrawal');
    expect(itemTitle(item('a', kind: InboxKind.cardPayment)), 'Card bill paid');
    const upi = PaymentMethod.upi;
    expect(itemTitle(item('a', kind: InboxKind.moneyIn, method: upi, payee: 'ACME')), 'From ACME');
    expect(itemTitle(item('a', kind: InboxKind.moneyIn, method: upi, payee: null)), 'From Unknown');
    // Money onto a card is a refund (owner, 29 Dec 2026).
    expect(itemTitle(item('a', kind: InboxKind.moneyIn, payee: 'ACME')), 'Refund from ACME');
    expect(itemTitle(item('a', kind: InboxKind.moneyIn, payee: null)), 'Refund');
    expect(itemTitle(item('a', payee: null)), 'Payment');
  });
}
