import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/card_bills/card_bills.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/card_bill_setting.dart';

/// "Not my spending" and refunds from the Review Inbox (round 66; owner, 29
/// Dec 2026). Every name, digit and amount is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late CardBills bills;
  late String home;
  late String kiwi;
  final now = DateTime(2026, 12, 28, 9);

  Future<String> spend(int rupees, DateTime at, {String? on, String shop = 'Green Basket', bool notMine = false}) =>
      ledger.recordExpense(
        amountPaise: rupees * 100,
        method: PaymentMethod.creditCard,
        fundingAccountId: on ?? home,
        categoryId: 'category-food',
        occurredAt: at,
        merchant: shop,
        notMine: notMine,
      );
  Future<SpendingReport> december() => ledger.spending(DateTime(2026, 12), DateTime(2027));
  Future<int> bill(String card) async =>
      (await bills.billDue((await ledger.getAccount(card))!, DateTime(2027, 1, 18)))!.totalPaise;

  Future<void> family({bool on = true}) =>
      ledger.saveAccountDetails(home, nickname: 'Home card', isDefault: false, billDueDay: 18, forFamily: on);

  IncomingSms paid(int rupees, DateTime at) => IncomingSms(
    address: 'AX-YESBNK-S',
    body: 'INR $rupees.00 spent on YES BANK Card X4417 @UPI_GREEN BASKET ${at.day}-${at.month}-${at.year} 10:39:21 am.',
    receivedAt: at,
  );
  IncomingSms refund(int rupees, DateTime at) => IncomingSms(
    address: 'AX-YESBNK-S',
    body:
        'An amount of INR $rupees.00 received on your YES BANK Credit Card ending 4417 from UPI RF 633400000002 on '
        '${at.day}-12-26. Current Total Amount Due is INR 1540.00 and Min Amount Due INR 250 due on 05-01-27. '
        '- YES BANK LTD',
    receivedAt: at,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    home = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Home card',
      bankCode: 'RBLBNK',
      last4: '6642',
      billDueDay: 18,
    );
    kiwi = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankCode: 'YESBNK',
      last4: '4417',
      billDueDay: 18,
    );
    inbox = CaptureInboxEngine(db, ledger, clock: () => now);
    bills = CardBills(ledger, inbox, clock: () => now, paid: CardBillsPaidStore(db));
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  group('not my spending', () {
    test('counts in the card’s bill and in no total', () async {
      await spend(420, DateTime(2026, 12, 20, 13), shop: 'Lake Mess');
      final id = await spend(3400, DateTime(2026, 12, 20, 17), notMine: true);
      final report = await december();
      expect(report.totalPaise, 42000);
      expect(report.byCategory, [('category-food', 42000)]);
      expect(report.byMethod, [(PaymentMethod.creditCard, 42000)]);
      expect([for (final shop in report.byShop) shop.name], ['Lake Mess']);
      expect((await ledger.watchMonthSpending(now).first)[home], 42000);
      expect((await ledger.spendingTrends(now)).soFarPaise, 42000);
      // Still listed, and on the bill.
      expect(report.entries.firstWhere((e) => e.id == id).notMine, isTrue);
      expect(await bill(home), 382000);
    });

    test('its refund is not the owner’s either, and lowers the bill', () async {
      final id = await spend(3400, DateTime(2026, 12, 20), notMine: true);
      await ledger.recordRefund(
        originalId: id,
        amountPaise: 40000,
        method: PaymentMethod.creditCard,
        destinationAccountId: home,
        occurredAt: DateTime(2026, 12, 22),
      );
      final report = await december();
      expect(report.totalPaise, 0);
      expect(report.entries.every((e) => e.notMine), isTrue);
      expect(await bill(home), 300000);
    });

    test('an edit keeps it unless told, and Undo puts it back', () async {
      final id = await spend(500, DateTime(2026, 12, 20), notMine: true);
      Future<void> edit({bool? notMine}) => ledger.editExpense(
        id,
        amountPaise: 60000,
        method: PaymentMethod.creditCard,
        fundingAccountId: home,
        categoryId: 'category-food',
        occurredAt: DateTime(2026, 12, 20),
        notMine: notMine,
      );
      await edit();
      expect((await ledger.getExpense(id))!.notMine, isTrue);
      await edit(notMine: false);
      expect((await december()).totalPaise, 60000);
      await ledger.undo(id, expectedRevision: 3);
      expect((await ledger.getExpense(id))!.notMine, isTrue);
    });

    test('splitting one makes it the owner’s again', () async {
      final id = await spend(900, DateTime(2026, 12, 20), notMine: true);
      await ledger.editSplit(
        id,
        billPaise: 90000,
        method: PaymentMethod.creditCard,
        fundingAccountId: home,
        categoryId: 'category-food',
        occurredAt: DateTime(2026, 12, 20),
        shares: const [BillShare(person: 'Arun', amountPaise: 45000)],
      );
      expect((await ledger.getExpense(id))!.notMine, isFalse);
      expect((await december()).totalPaise, 45000, reason: 'only their own share');
    });
  });

  group('used for family', () {
    test('a new payment starts as not my spending, one by one and all together', () async {
      await ledger.saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false, forFamily: true);
      expect((await ledger.getAccount(kiwi))!.forFamily, isTrue);
      await inbox.ingest([
        for (final (i, rupees) in [340, 120, 80].indexed) paid(rupees, DateTime(2026, 12, 20 + i, 11)),
      ]);
      final ids = [for (final item in (await inbox.view()).items) item.id];
      final one = await inbox.confirm(ids.first);
      expect((await ledger.getExpense(one))!.notMine, isTrue);
      await inbox.confirmAll(ids.skip(1));
      expect((await december()).entries, hasLength(3));
      expect((await december()).totalPaise, 0);
      expect(
        (await ledger
                .saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false)
                .then((_) => ledger.getAccount(kiwi)))!
            .forFamily,
        isTrue,
        reason: 'left out, it stays',
      );
    });

    test('changes every saved payment as one change, but never a split one', () async {
      await spend(100, DateTime(2025, 3, 2));
      await spend(220, DateTime(2026, 12, 20));
      await spend(300, DateTime(2026, 12, 21), on: kiwi);
      await spend(50, DateTime(2026, 12, 21), notMine: true);
      await ledger.recordSplit(
        billPaise: 90000,
        method: PaymentMethod.creditCard,
        fundingAccountId: home,
        categoryId: 'category-food',
        occurredAt: DateTime(2026, 12, 22),
        shares: const [BillShare(person: 'Arun', amountPaise: 45000)],
      );
      final before = await bill(home);
      expect(await ledger.stillMine(home), (count: 2, paise: 32000));
      final changed = (await ledger.markAllNotMine(home))!;
      expect(await ledger.stillMine(home), (count: 0, paise: 0));
      expect((await december()).totalPaise, 30000 + 45000);
      expect(await bill(home), before);
      expect(await ledger.markAllNotMine(home), isNull);
      await ledger.undo(changed.id, expectedRevision: changed.revision);
      expect(await ledger.stillMine(home), (count: 2, paise: 32000));
    });

    test('switched off, saved ones stay as they are', () async {
      await family();
      await spend(220, DateTime(2026, 12, 20), notMine: true);
      await family(on: false);
      expect((await december()).totalPaise, 0);
    });
  });

  group('a refund from the inbox', () {
    test('is for the one purchase with its amount, and saves as its refund, with Undo', () async {
      final travels = await spend(640, DateTime(2026, 12, 18, 9), on: kiwi, shop: 'Lake Travels');
      await spend(1120, DateTime(2026, 12, 19), on: kiwi);
      await inbox.ingest([refund(640, DateTime(2026, 12, 27, 17))]);
      final view = await inbox.view();
      final item = view.items.single;
      expect(item.isCardRefund, isTrue);
      expect(view.refunds[item.id]!.id, travels);

      final id = await inbox.confirmRefund(item.id, purchaseId: travels);
      expect((await ledger.getRefund(id))!.originalId, travels);
      expect((await december()).totalPaise, 112000);
      expect(await bill(kiwi), 112000);
      expect((await inbox.view()).isEmpty, isTrue);

      await inbox.undoConfirm(item.id);
      expect((await december()).totalPaise, 176000);
      expect((await inbox.view()).refunds, hasLength(1));
    });

    test('offers its card’s purchases that can still take it, the same amount first, then the newest', () async {
      final old = await spend(700, DateTime(2026, 9, 28), on: kiwi, shop: 'Day 90');
      await spend(700, DateTime(2026, 9, 27), on: kiwi, shop: 'Too old');
      final same = await spend(640, DateTime(2026, 12, 1), on: kiwi);
      final bigger = await spend(900, DateTime(2026, 12, 20), on: kiwi);
      await spend(639, DateTime(2026, 12, 20), on: kiwi, shop: 'Too small');
      await spend(900, DateTime(2026, 12, 20), shop: 'Another card');
      await spend(900, DateTime(2026, 12, 28), on: kiwi, shop: 'Bought after');
      final used = await spend(900, DateTime(2026, 12, 21), on: kiwi, shop: 'Mostly refunded');
      await ledger.recordRefund(
        originalId: used,
        amountPaise: 50000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: DateTime(2026, 12, 22),
      );
      await inbox.ingest([refund(640, DateTime(2026, 12, 27, 17))]);
      final item = (await inbox.view()).items.single;
      expect([for (final e in await inbox.refundPurchases(item)) e.id], [same, bigger, old]);
    });

    test('with two of its amount, or none, nothing is suggested', () async {
      await inbox.ingest([refund(640, DateTime(2026, 12, 27, 17))]);
      expect((await inbox.view()).refunds, isEmpty);
      await spend(640, DateTime(2026, 12, 18), on: kiwi);
      await spend(640, DateTime(2026, 12, 19), on: kiwi);
      expect((await inbox.view()).refunds, isEmpty);
    });

    test('not in Loopd only lowers the card’s bill; it can be deleted and brought back', () async {
      await spend(1540, DateTime(2026, 12, 20), on: kiwi);
      await inbox.ingest([refund(640, DateTime(2026, 12, 27, 17))]);
      final item = (await inbox.view()).items.single;
      final id = await inbox.confirmRefund(item.id);
      final report = await december();
      expect(report.totalPaise, 154000);
      expect(await bill(kiwi), 90000);
      final entry = report.entries.firstWhere((e) => e.id == id);
      expect((entry.isRefund, entry.originalId, entry.accountId), (true, null, kiwi));
      expect(entry.amountPaise, 64000);

      final revision = await ledger.delete(id);
      expect(await bill(kiwi), 154000);
      await ledger.undo(id, expectedRevision: revision);
      expect(await bill(kiwi), 90000);
      await inbox.undoConfirm(item.id);
      expect(await bill(kiwi), 154000);
      expect((await inbox.view()).items, hasLength(1));
    });

    test('one typed in by hand already takes its message, and adds nothing', () async {
      final id = await spend(640, DateTime(2026, 12, 18), on: kiwi);
      await ledger.recordRefund(
        originalId: id,
        amountPaise: 64000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: DateTime(2026, 12, 27, 9),
      );
      await inbox.ingest([refund(640, DateTime(2026, 12, 27, 17))]);
      expect((await inbox.view()).isEmpty, isTrue);
      expect(await bill(kiwi), 0);
    });

    test('a payment is never saved as a refund, and a bank account has no bill to lower', () async {
      await inbox.ingest([paid(340, DateTime(2026, 12, 20, 11))]);
      await expectLater(inbox.confirmRefund((await inbox.view()).items.single.id), throwsA(isA<InboxException>()));
      final bank = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary');
      await expectLater(
        ledger.recordBillCredit(amountPaise: 100, cardId: bank, occurredAt: now),
        throwsA(isA<LedgerException>()),
      );
    });
  });
}
