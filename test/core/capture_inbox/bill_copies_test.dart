import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/bill_copies.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/ledger/banks.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// Which messages tell of the same card bill (owner, 30 Nov 2026).
void main() {
  final start = DateTime(2026, 11, 10, 9);

  InboxItem bill(
    String id, {
    required bool app,
    String? card = 'kiwi',
    String? last4 = '4417',
    String sender = 'YESBNK',
    int rupees = 500,
    Duration after = Duration.zero,
    PaymentMethod method = PaymentMethod.creditCard,
  }) => InboxItem(
    id: id,
    kind: InboxKind.cardPayment,
    amountPaise: rupees * 100,
    occurredAt: start.add(after),
    receivedAt: start.add(after),
    transactionId: 't$id',
    senderCode: sender,
    method: method,
    isFromBillApp: app,
    last4: last4,
    accountId: card,
  );

  test('the one that came first stays', () {
    const later = Duration(hours: 1);
    expect(billCopies([bill('card', app: false), bill('app', app: true, after: later)]), {'app': 'card'});
    expect(billCopies([bill('card', app: false, after: later), bill('app', app: true)]), {'card': 'app'});
  });

  test('two or three of the same digits do not join an unsaved card’s bill', () {
    for (final (digits, joined) in [('17', false), ('417', false), ('4417', true)]) {
      final card = bill('card', app: false, card: null, last4: digits);
      final app = bill('app', app: true, card: null, last4: digits, after: const Duration(hours: 1));
      expect(billCopies([card, app]).isNotEmpty, joined, reason: digits);
    }
  });

  test('an answered one is always the first, and two answered ones are left alone', () {
    final card = bill('card', app: false);
    final app = bill('app', app: true, after: const Duration(hours: 1));
    expect(billCopies([card], answered: [app]), {'card': 'app'});
    expect(billCopies([], answered: [card, app]), isEmpty);
  });

  test('another amount, another card or more than three days is another bill', () {
    final card = bill('card', app: false);
    expect(billCopies([card, bill('app', app: true, rupees: 501)]), isEmpty);
    expect(billCopies([card, bill('app', app: true, card: 'gold')]), isEmpty);
    expect(billCopies([card, bill('app', app: true, card: null)]), isEmpty);
    expect(billCopies([card, bill('app', app: true, after: const Duration(days: 3))]), hasLength(1));
    expect(billCopies([card, bill('app', app: true, after: const Duration(days: 3, minutes: 1))]), isEmpty);
  });

  test('before the card is saved, the bank and all four digits must match', () {
    final card = bill('card', app: false, card: null);
    expect(billCopies([card, bill('app', app: true, card: null)]), hasLength(1));
    expect(billCopies([card, bill('app', app: true, card: null, sender: 'RBLBNK')]), isEmpty);
    expect(billCopies([card, bill('app', app: true, card: null, last4: '9021')]), isEmpty);
    final short = bill('short', app: false, card: null, last4: null);
    expect(billCopies([short, bill('app', app: true, card: null, last4: null)]), isEmpty);
  });

  test('two of the same sort are two bills, and an unclear one is not guessed', () {
    expect(billCopies([bill('a', app: false), bill('b', app: false)]), isEmpty);
    expect(billCopies([bill('a', app: true), bill('b', app: true)]), isEmpty);
    expect(billCopies([bill('a', app: false), bill('b', app: false), bill('app', app: true)]), isEmpty);
  });

  test('the bank’s debit is never a copy', () {
    expect(billCopies([bill('bank', app: false, method: PaymentMethod.upi), bill('app', app: true)]), isEmpty);
  });

  test('a bank is known by how a message names it', () {
    expect(bankCalled('YES Bank')?.code, 'YESBNK');
    expect(bankCalled('rbl')?.code, 'RBLBNK');
    expect(bankCalled('SBI')?.code, 'SBIINB');
    expect(bankCalled('HDFC Bank')?.code, 'HDFCBK');
    expect(bankCalled('Some New Bank'), isNull);
  });
}
