import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/card_bills/card_bills.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/features/accounts/presentation/bill_path.dart';

/// The numbers behind a card's bill panel. Made-up card and amounts.
void main() {
  const kiwi = LedgerAccount(
    id: 'kiwi',
    kind: AccountKind.creditCard,
    nickname: 'Kiwi',
    isDefault: true,
    billDueDay: 5,
  );

  SpendingEntry entry(String day, int rupees, {bool refund = false, int friends = 0}) => SpendingEntry(
    id: '$day-$rupees',
    isRefund: refund,
    occurredAt: DateTime.parse(day),
    localDate: day,
    amountPaise: rupees * 100,
    splitPaise: friends * 100,
    method: PaymentMethod.creditCard,
    accountId: 'kiwi',
    accountName: 'Kiwi',
    categoryId: 'category-food',
  );

  BillPath path(DateTime now, List<SpendingEntry> entries, {int last = 0}) => BillPath.of(
    CardBill(
      card: kiwi,
      due: DateTime(2026, 12, 5),
      from: DateTime(2026, 11, 5),
      totalPaise: SpendingReport(entries).paidPaise,
      paidPaise: 0,
      entries: entries,
      lastTotalPaise: last * 100,
    ),
    now,
  );

  test('grows day by day, split bills whole and refunds taken off', () {
    final p = path(DateTime(2026, 11, 8, 23), [
      entry('2026-11-08', 200, refund: true),
      entry('2026-11-07', 400, friends: 800),
      entry('2026-11-05', 500),
    ], last: 1820);
    expect(p.days, 30);
    expect(p.closesIn, 27);
    expect(p.growth, [50000, 50000, 170000, 150000]);
    expect(p.lastPaise, 182000);
    expect(p.pacePaise, 1130000, reason: '₹1,500 in 4 of 30 days is ₹11,250, to the nearest ₹100');
  });

  test('no guess in the first two days, with nothing spent, or for an empty last bill', () {
    expect(path(DateTime(2026, 11, 6), [entry('2026-11-05', 500)]).pacePaise, isNull);
    expect(path(DateTime(2026, 11, 7), [entry('2026-11-05', 500)]).pacePaise, 500000);
    final empty = path(DateTime(2026, 11, 20), const []);
    expect((empty.pacePaise, empty.lastPaise, empty.growth.last), (null, null, 0));
  });

  test('on its last day it is never less than what is spent', () {
    final p = path(DateTime(2026, 12, 4, 20), [entry('2026-11-10', 1830)]);
    expect((p.closesIn, p.growth.length, p.pacePaise), (1, 30, 183000));
  });
}
