import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/ledger/spending_trends.dart';

/// Spending trends (Phase 11, part 2): the six months, the categories
/// against the same days of last month and the weekday averages. Amounts are
/// in paise and made up.
void main() {
  var n = 0;
  SpendingEntry spent(String date, int rupees, {String category = 'food', int refunded = 0}) => SpendingEntry(
    id: 'e${n++}',
    isRefund: false,
    occurredAt: DateTime.parse(date).toUtc(),
    localDate: date,
    amountPaise: rupees * 100,
    method: PaymentMethod.upi,
    accountId: 'bank',
    accountName: 'Primary',
    categoryId: category,
    refundedPaise: refunded * 100,
  );
  SpendingEntry refund(String date, int rupees) => SpendingEntry(
    id: 'r${n++}',
    isRefund: true,
    occurredAt: DateTime.parse(date).toUtc(),
    localDate: date,
    amountPaise: rupees * 100,
    method: PaymentMethod.upi,
    accountId: 'bank',
    accountName: 'Primary',
    categoryId: 'shopping',
  );
  // Sunday 15 November 2026.
  final today = DateTime(2026, 11, 15, 21, 30);

  group('month by month', () {
    test('six months, this month only up to today, and the average of the whole months', () {
      final t = SpendingTrends.from(
        [
          spent('2026-06-03', 410),
          spent('2026-08-20', 930),
          spent('2026-10-31', 640),
          spent('2026-11-15', 250),
          spent('2026-11-16', 999), // dated after today: not counted yet
        ],
        today: today,
        firstDate: '2026-06-01',
      );
      expect([for (final m in t.months) m.month], [for (var m = 6; m <= 11; m++) DateTime(2026, m)]);
      expect([for (final m in t.months) m.paise], [41000, 0, 93000, 0, 64000, 25000]);
      expect(t.months.every((m) => m.recorded), isTrue);
      expect(t.soFarPaise, 25000);
      // June to October: 1,980 over five months.
      expect(t.averagePaise, 39600);
      expect(t.isEmpty, isFalse);
    });

    test('a month before the first expense is left out, and the first month only counts on the line', () {
      final t = SpendingTrends.from(
        [spent('2026-09-20', 310), spent('2026-10-05', 930)],
        today: today,
        firstDate: '2026-09-20',
      );
      expect([for (final m in t.months) m.recorded], [false, false, false, true, true, true]);
      // September was recorded from the 20th: only October is a whole month,
      // and one month is no average.
      expect([for (final m in t.months) m.whole], [false, false, false, false, true, true]);
      expect(t.averagePaise, isNull);
    });

    test('in the first month there is no average and nothing to compare with', () {
      final t = SpendingTrends.from([spent('2026-11-03', 160)], today: today, firstDate: '2026-11-03');
      expect(t.averagePaise, isNull);
      expect(t.lastByNowPaise, isNull);
      expect(t.changePaise, isNull);
      expect(t.comparedFrom, DateTime(2027, 1, 2));
    });

    test('nothing ever spent', () {
      final t = SpendingTrends.from(const [], today: today, firstDate: null);
      expect(t.isEmpty, isTrue);
      expect(t.months.any((m) => m.recorded), isFalse);
      expect(t.comparedFrom, isNull);
    });

    test('a refund lowers its purchase, and the refund itself counts for nothing', () {
      final t = SpendingTrends.from(
        [spent('2026-10-28', 2499, category: 'shopping', refunded: 2499), refund('2026-11-14', 2499)],
        today: today,
        firstDate: '2026-10-01',
      );
      expect(t.months[4].paise, 0);
      expect(t.soFarPaise, 0);
    });
  });

  group('this month against last', () {
    final rows = [
      spent('2026-10-01', 1900, category: 'shopping'),
      spent('2026-10-15', 2130, category: 'fuel'),
      spent('2026-10-16', 5000, category: 'fuel'), // after 15 Oct: not compared
      spent('2026-10-09', 1120, category: 'snacks'),
      spent('2026-10-12', 3120, category: 'bills'),
      spent('2026-11-02', 4750, category: 'shopping'),
      spent('2026-11-09', 1800, category: 'fuel'),
      spent('2026-11-05', 3120, category: 'bills'),
    ];

    test('by the same day: November so far against 1 to 15 October', () {
      final t = SpendingTrends.from(rows, today: today, firstDate: '2026-10-01');
      expect(t.lastMonthDay, DateTime(2026, 10, 15));
      expect(t.lastByNowPaise, (1900 + 2130 + 1120 + 3120) * 100);
      expect(t.changePaise, (4750 + 1800 + 3120 - 1900 - 2130 - 1120 - 3120) * 100);
      expect(t.comparedFrom, isNull);
    });

    test('each category, the most spent this month first; one spent only last month comes last', () {
      final t = SpendingTrends.from(rows, today: today, firstDate: '2026-10-01');
      expect(
        [for (final k in t.categories) (k.categoryId, k.nowPaise, k.thenPaise)],
        [('shopping', 475000, 190000), ('bills', 312000, 312000), ('fuel', 180000, 213000), ('snacks', 0, 112000)],
      );
      expect(t.mostUp?.categoryId, 'shopping');
      expect(t.mostDown?.categoryId, 'snacks');
    });

    test('on the 1st nothing is compared, as the day has only begun; on the 2nd it is', () {
      final spending = [spent('2026-12-01', 410), spent('2027-01-02', 250)];
      final first = SpendingTrends.from(spending, today: DateTime(2027, 1, 1, 0, 4), firstDate: '2026-11-20');
      expect(first.lastByNowPaise, isNull);
      expect(first.changePaise, isNull);
      expect(first.mostDown, isNull);
      expect(first.categories, isEmpty);
      expect(first.comparedFrom, DateTime(2027, 1, 2));
      final second = SpendingTrends.from(spending, today: DateTime(2027, 1, 2, 9), firstDate: '2026-11-20');
      expect(second.changePaise, -16000);
      expect(second.comparedFrom, isNull);
    });

    test('the 31st is set against the last day of a shorter month', () {
      final t = SpendingTrends.from(
        [spent('2027-02-28', 530), spent('2027-03-31', 730)],
        today: DateTime(2027, 3, 31),
        firstDate: '2027-01-10',
      );
      expect(t.lastMonthDay, DateTime(2027, 2, 28));
      expect(t.changePaise, 20000);
    });

    test('last month is compared only when it was recorded from its first day', () {
      final started = SpendingTrends.from(rows, today: today, firstDate: '2026-10-02');
      expect(started.lastByNowPaise, isNull);
      expect(started.categories.every((k) => k.thenPaise == null), isTrue);
      expect(started.mostUp, isNull);
      expect(started.comparedFrom, DateTime(2026, 12, 2));
      // Only the categories spent this month are listed then.
      expect([for (final k in started.categories) k.categoryId], ['shopping', 'bills', 'fuel']);

      final fromTheFirst = SpendingTrends.from(rows, today: today, firstDate: '2026-10-01');
      expect(fromTheFirst.lastByNowPaise, isNotNull);
    });
  });

  group('by day of the week', () {
    test('an average day over the 8 weeks before today, each weekday counted 8 times', () {
      final t = SpendingTrends.from(
        [
          spent('2026-11-14', 1640), // a Saturday
          spent('2026-11-07', 800), // a Saturday
          spent('2026-09-20', 5000), // a Sunday, 8 weeks ago to the day
          spent('2026-09-19', 9999), // a day earlier: outside the 8 weeks
          spent('2026-11-15', 7777), // today: not counted until it is over
        ],
        today: today,
        firstDate: '2026-06-01',
      );
      expect(t.weekdaysFrom, DateTime(2026, 9, 20));
      expect(t.weekdaysShort, isFalse);
      expect(t.weekdayPaise, [0, 0, 0, 0, 0, 30500, 62500]);
      expect(t.biggestWeekday, DateTime.sunday);
    });

    test('they start at the first expense when that is later, and a weekday not yet come is null', () {
      final t = SpendingTrends.from(
        [spent('2026-11-12', 310), spent('2026-11-14', 930)],
        today: today,
        firstDate: '2026-11-12', // a Thursday
      );
      expect(t.weekdaysShort, isTrue);
      expect(t.weekdaysFrom, DateTime(2026, 11, 12));
      expect(t.weekdayPaise, [null, null, null, 31000, 0, 93000, null]);
      expect(t.biggestWeekday, DateTime.saturday);
    });

    test('on the first day there is nothing yet', () {
      final t = SpendingTrends.from([spent('2026-11-15', 310)], today: today, firstDate: '2026-11-15');
      expect(t.weekdayPaise.every((v) => v == null), isTrue);
      expect(t.biggestWeekday, isNull);
    });
  });

  group('from the ledger', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late AppDatabase db;
    late LedgerEngine ledger;
    late String primary;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      ledger = LedgerEngine(db, clock: today.toUtc);
      await ledger.ensureDefaults();
      primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '1111');
    });
    tearDown(() => db.close());

    Future<String> spend(DateTime at, int rupees, {String category = 'category-food'}) => ledger.recordExpense(
      amountPaise: rupees * 100,
      method: PaymentMethod.upi,
      fundingAccountId: primary,
      categoryId: category,
      occurredAt: at,
    );

    test('counts expenses as Money does, from the first live expense', () async {
      final deleted = await spend(DateTime(2026, 8, 3, 12), 700);
      await ledger.delete(deleted);
      await spend(DateTime(2026, 10, 1, 9), 1530);
      final order = await spend(DateTime(2026, 10, 10, 9), 2400, category: 'category-shopping');
      await spend(DateTime(2026, 11, 3, 9), 930);
      // Refunded in November: it lowers October.
      await ledger.recordRefund(
        originalId: order,
        amountPaise: 40000,
        method: PaymentMethod.upi,
        destinationAccountId: primary,
        occurredAt: DateTime(2026, 11, 4, 9),
      );
      // Money in is never spending.
      await ledger.recordIncome(amountPaise: 500000, toAccountId: primary, occurredAt: DateTime(2026, 11, 5, 9));

      final t = await ledger.spendingTrends(today);
      expect([for (final m in t.months) m.recorded], [false, false, false, false, true, true]);
      expect(t.months[4].paise, 353000);
      expect(t.soFarPaise, 93000);
      expect(t.lastByNowPaise, 353000);
      expect(t.changePaise, -260000);
      expect(t.categories.first.categoryId, 'category-food');

      expect(await ledger.watchSpendingTrends(today).first, isA<SpendingTrends>());
    });
  });
}
