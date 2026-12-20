import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

// Made-up shops and amounts (round 50).
SpendingEntry _entry(
  String id,
  String? merchant,
  int paise, {
  String day = '2026-12-12',
  String category = 'food',
  bool refund = false,
  int refunded = 0,
  int split = 0,
  int back = 0,
}) => SpendingEntry(
  id: id,
  isRefund: refund,
  occurredAt: DateTime.parse('${day}T13:00:00'),
  localDate: day,
  amountPaise: paise,
  method: PaymentMethod.upi,
  accountId: 'acc',
  accountName: 'Primary',
  categoryId: category,
  merchant: merchant,
  refundedPaise: refunded,
  splitPaise: split,
  splitBackPaise: back,
);

void main() {
  test('a shop is its Paid to name, capitals and spaces ignored', () {
    expect(SpendingEntry.shopKeyOf('  Saravana   BHAVAN '), 'saravana bhavan');
    expect(SpendingEntry.shopKeyOf('   '), isNull);
    expect(SpendingEntry.shopKeyOf(null), isNull);
  });

  test('byShop adds up each shop as Money counts it, largest first', () {
    final report = SpendingReport([
      // Newest first, as the ledger gives them.
      _entry('a', 'Saravana Bhavan', 70000, split: 2 * 70000, back: 70000), // ₹2,100 bill, ₹700 back
      _entry('r', 'Saravana Bhavan', 20000, refund: true),
      _entry('b', 'City Fuels', 210000, category: 'category-fuel'), // not a shop to compare
      _entry('f', 'Green Leaf Cafe', 110000),
      _entry('g', 'Safe Life', 330000, category: 'category-insurance'), // nor is insurance
      _entry('c', 'saravana  bhavan', 120000, category: 'snacks', refunded: 20000),
      _entry('d', null, 50000),
      _entry('e', 'Tea Point', 7000, refunded: 7000), // all refunded: counts nothing
    ]);

    final shops = report.byShop;
    expect([for (final s in shops) s.key], ['saravana bhavan', 'green leaf cafe']);
    final saravana = shops.first;
    // ₹1,400 still counted of the split bill, plus ₹1,200 less ₹200 refunded.
    expect(saravana.paise, 2 * 70000 + 100000);
    expect(saravana.count, 2);
    // The newest purchase names it.
    expect(saravana.name, 'Saravana Bhavan');
    expect(saravana.categoryId, 'food');

    final one = report.shop('saravana bhavan');
    expect([for (final e in one.entries) e.id], ['a', 'c']);
    expect(one.totalPaise, saravana.paise);
  });
}
