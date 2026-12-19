import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// A made-up half year up to Sunday 15 Nov 2026, for the spending trends'
/// tests and pictures (round 46). From 20 Sep, the 8 weeks before today,
/// every day has one purchase set by its weekday, so an average day is
/// close to those amounts; a few bills and one-offs sit on top. Names and
/// digits are invented.
Future<void> seedTrends(LedgerEngine ledger) async {
  final primary = await ledger.addAccount(
    kind: AccountKind.bank,
    name: 'Primary',
    bankName: 'Federal Bank',
    last4: '2210',
    makeDefault: true,
  );
  final kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankName: 'YES BANK', last4: '4417');

  Future<void> spend(DateTime day, int rupees, String category, {bool card = false}) => ledger.recordExpense(
    amountPaise: rupees * 100,
    method: card ? PaymentMethod.creditCard : PaymentMethod.upi,
    fundingAccountId: card ? kiwi : primary,
    categoryId: 'category-$category',
    occurredAt: DateTime(day.year, day.month, day.day, 12),
  );

  // June to August, and September before the 8 weeks: a bill, a shop and
  // food each month.
  for (final (month, shop, food) in const [(6, 14200, 10130), (7, 17650, 10470), (8, 15300, 10485), (9, 11900, 9200)]) {
    await spend(DateTime(2026, month, 5), 3120, 'bills', card: true);
    await spend(DateTime(2026, month, 12), shop, 'shopping', card: true);
    await spend(DateTime(2026, month, 16), food, 'food');
  }

  // Each day from 20 Sep to 14 Nov, by weekday, Monday first.
  const byWeekday = [
    (620, 'groceries'),
    (560, 'travel'),
    (710, 'food'),
    (590, 'snacks'),
    (1120, 'food'),
    (1840, 'shopping'),
    (1360, 'food'),
  ];
  for (
    var day = DateTime(2026, 9, 20);
    day.isBefore(DateTime(2026, 11, 15));
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    final (rupees, category) = byWeekday[day.weekday - 1];
    await spend(day, rupees, category, card: category == 'shopping');
  }

  // On top: the bills, fuel and one big shop this month.
  await spend(DateTime(2026, 10, 5), 3120, 'bills', card: true);
  await spend(DateTime(2026, 10, 9), 2130, 'fuel', card: true);
  await spend(DateTime(2026, 11, 5), 3120, 'bills', card: true);
  await spend(DateTime(2026, 11, 9), 1800, 'fuel', card: true);
  await spend(DateTime(2026, 11, 11), 2850, 'shopping', card: true);
  await spend(DateTime(2026, 11, 15), 320, 'food');
}
