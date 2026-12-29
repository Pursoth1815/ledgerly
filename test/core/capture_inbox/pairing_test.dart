import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/pairing.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// Which two messages are shown as one (owner, 21 and 30 Nov 2026).
void main() {
  final start = DateTime(2026, 11, 10, 9);

  InboxItem item(
    String id,
    InboxKind kind, {
    String? account = 'primary',
    PaymentMethod method = PaymentMethod.upi,
    int rupees = 500,
    Duration after = Duration.zero,
    String? reference,
  }) => InboxItem(
    id: id,
    kind: kind,
    amountPaise: rupees * 100,
    occurredAt: start.add(after),
    receivedAt: start.add(after),
    transactionId: 't$id',
    senderCode: 'FEDBNK',
    method: method,
    accountId: account,
    payee: id,
    reference: reference,
  );
  InboxItem out(String id, {Duration after = Duration.zero, String? reference, String? account = 'primary'}) =>
      item(id, InboxKind.spend, after: after, reference: reference, account: account);
  InboxItem into(String id, {Duration after = Duration.zero, String? reference, String? account = 'savings'}) =>
      item(id, InboxKind.moneyIn, after: after, reference: reference, account: account);
  InboxItem billOut(String id) => item(id, InboxKind.cardPayment);
  InboxItem billIn(String id, {String card = 'kiwi'}) =>
      item(id, InboxKind.cardPayment, account: card, method: PaymentMethod.creditCard);

  test('a card bill told by the bank and the card is a sure pair', () {
    final view = pairUp([billOut('a'), billIn('b')]);
    expect(view.items, isEmpty);
    expect(view.pairs.single.kind, PairKind.cardBill);
    expect(view.pairs.single.evidence, PairEvidence.bothSides);
    expect(view.pairs.single.isSure, isTrue);
    expect(view.count, 1);
  });

  test('a refund onto a card is never the other half of a bill or a transfer', () {
    final refund = item('b', InboxKind.moneyIn, account: 'kiwi', method: PaymentMethod.creditCard);
    expect(pairUp([billOut('a'), refund]).pairs.single.into, isNull);
    expect(pairUp([billOut('a'), refund]).items, [refund]);
    expect(pairUp([out('a'), refund]).pairs, isEmpty);
  });

  test('a transfer with the same reference is a sure pair', () {
    final view = pairUp([out('a', reference: '612345678901'), into('b', reference: '612345678901')]);
    expect(view.pairs.single.kind, PairKind.transfer);
    expect(view.pairs.single.evidence, PairEvidence.sameReference);
  });

  test('a word read as a reference never makes a pair sure', () {
    final view = pairUp([out('a', reference: 'unding'), into('b', reference: 'unding')]);
    expect(view.pairs.single.evidence, PairEvidence.sameAmount);
  });

  test('a transfer with only the same amount is unsure', () {
    final view = pairUp([out('grocer'), into('friend', after: const Duration(days: 1))]);
    expect(view.pairs.single.isSure, isFalse);
  });

  test('a bill the bank did not name is unsure, not spending', () {
    final view = pairUp([out('a'), billIn('b')]);
    expect(view.pairs.single.kind, PairKind.cardBill);
    expect(view.pairs.single.isSure, isFalse);
  });

  test('three days pair, in either order; more do not', () {
    expect(pairUp([out('a'), into('b', after: const Duration(days: 3))]).pairs, hasLength(1));
    expect(pairUp([out('a', after: const Duration(days: 3)), into('b')]).pairs, hasLength(1));
    expect(pairUp([out('a'), into('b', after: const Duration(days: 3, minutes: 1))]).pairs, isEmpty);
  });

  test('different amounts, the same account, and unsaved accounts do not pair', () {
    expect(pairUp([out('a'), item('b', InboxKind.moneyIn, account: 'savings', rupees: 501)]).pairs, isEmpty);
    expect(pairUp([out('a'), into('b', account: 'primary')]).pairs, isEmpty);
    expect(pairUp([out('a'), into('b', account: null)]).pairs, isEmpty);
    expect(pairUp([out('a', account: null), into('b')]).pairs, isEmpty);
  });

  test('a card purchase, an ATM withdrawal and two payments are never half of a pair', () {
    final purchase = item('a', InboxKind.spend, account: 'kiwi', method: PaymentMethod.creditCard);
    expect(pairUp([purchase, into('b')]).pairs, isEmpty);
    expect(pairUp([item('a', InboxKind.atm), into('b')]).pairs, isEmpty);
    expect(pairUp([out('a'), out('b', account: 'savings')]).pairs, isEmpty);
    // A bill never goes into a bank account: it asks which card instead.
    final bill = pairUp([billOut('a'), into('b')]);
    expect(bill.pairs.single.into, isNull);
    expect(bill.items.single.id, 'b');
  });

  test('two possible halves: nothing is paired, and the payment is not a one-tap save', () {
    final view = pairUp([out('a'), into('b'), into('c')]);
    expect(view.pairs, isEmpty);
    expect(view.items, hasLength(3));
    final payment = view.items.firstWhere((i) => i.id == 'a');
    expect(payment.state, InboxState.needsLook);
    expect(payment.reasons.first, LookReason.maybeTransfer);
  });

  test('two payments and one possible half: neither payment is a one-tap save', () {
    final view = pairUp([out('a'), out('b'), into('c')]);
    expect(view.pairs, isEmpty);
    expect(view.items.where((i) => i.state == InboxState.needsLook).map((i) => i.id), ['a', 'b']);
  });

  test('a sure pair is taken first, and leaves the other payment ready', () {
    final view = pairUp([
      out('transfer', reference: '612345678901'),
      out('grocer', reference: '700000000001'),
      into('in', reference: '612345678901'),
    ]);
    expect(view.pairs.single.out.id, 'transfer');
    expect(view.items.single.id, 'grocer');
    expect(view.items.single.state, InboxState.ready);
  });

  test('a half with two sure matches is not given a weaker one', () {
    final view = pairUp([
      out('a', reference: '612345678901'),
      into('b', reference: '612345678901'),
      into('c', reference: '612345678901'),
      billIn('card'),
    ]);
    expect(view.pairs, isEmpty);
    expect(view.items.firstWhere((i) => i.id == 'a').state, InboxState.needsLook);
  });

  test('the same bill amount on two cards is not guessed', () {
    final view = pairUp([billOut('a'), billIn('b'), billIn('c', card: 'gold')]);
    // It asks which card; the two cards' own messages stay single items.
    expect(view.pairs.single.into, isNull);
    expect(view.items.map((i) => i.id), unorderedEquals(['b', 'c']));
  });

  group('a card bill only the bank tells about', () {
    test('asks which card, and is never sure', () {
      final view = pairUp([billOut('a')]);
      final pair = view.pairs.single;
      expect(view.items, isEmpty);
      expect((pair.kind, pair.evidence), (PairKind.cardBill, PairEvidence.bankSays));
      expect(pair.asksWhere, isTrue);
      expect(pair.isSure, isFalse);
    });

    test('asks even before the bank account is saved', () {
      expect(pairUp([item('a', InboxKind.cardPayment, account: null)]).pairs, hasLength(1));
    });

    test('the card saying it was paid does not ask', () {
      expect(pairUp([billIn('b')]).pairs, isEmpty);
    });

    test('is not asked about again after It’s a payment', () {
      final view = pairUp([billOut('a')], split: {('a', 'a')});
      expect(view.pairs, isEmpty);
      expect(view.items.single.id, 'a');
    });
  });

  test('what was lent is kept apart, and is never half of a pair', () {
    final lent = InboxItem(
      id: 'lent',
      kind: InboxKind.spend,
      amountPaise: 50000,
      occurredAt: start,
      receivedAt: start,
      transactionId: 't',
      method: PaymentMethod.upi,
      accountId: 'primary',
      payee: 'ASHA KUMAR',
      isLent: true,
    );
    final view = pairUp([lent, into('b')], ownName: 'Asha Kumar');
    expect(view.pairs, isEmpty);
    expect(view.items.single.id, 'b');
    expect(view.lent.single.id, 'lent');
    expect(view.count, 1);
  });

  test('Not a pair: shown separately, and the payment is ready again', () {
    final view = pairUp([out('a'), into('b')], split: {('a', 'b')});
    expect(view.pairs, isEmpty);
    expect(view.items.firstWhere((i) => i.id == 'a').state, InboxState.ready);
  });
}
