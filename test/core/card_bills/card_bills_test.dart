import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/card_bills/card_bills.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

import '../../support/fake_journey_platform.dart';

/// Card bills (Phase 6, part 5, round 29). Made-up card, shops and amounts.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late CardBills bills;
  late String kiwi;
  late String primary;
  var now = DateTime(2026, 12, 18, 8);

  Future<String> spend(int rupees, DateTime at, {String? on}) => ledger.recordExpense(
    amountPaise: rupees * 100,
    method: on == null ? PaymentMethod.creditCard : PaymentMethod.upi,
    fundingAccountId: on ?? kiwi,
    categoryId: miscCategoryId,
    occurredAt: at,
    merchant: 'LAKE MESS',
  );

  /// The card's own "payment received" SMS.
  Future<void> cardSays(int rupees, DateTime at) {
    final date = '${at.day.toString().padLeft(2, '0')}-${at.month.toString().padLeft(2, '0')}-${at.year}';
    return inbox.ingest([
      IncomingSms(
        address: 'AX-YESBNK-S',
        body: 'Payment of INR ${rupees.toString()}.00 has been received on your YES BANK Credit Card X4417 on $date.',
        receivedAt: at,
      ),
    ]);
  }

  /// The app that paid it says so too: the same bill.
  Future<void> appSays(int rupees, DateTime at) => inbox.ingest([
    IncomingSms(
      address: 'AX-KIWIAP-S',
      body: 'Your YES Bank Credit Card XXXX-4417 bill of Rs. $rupees.0 has been successfully paid via Kiwi.',
      receivedAt: at,
    ),
  ]);

  Future<CardBill> bill() async => (await bills.nextBills()).single;

  setUp(() async {
    now = DateTime(2026, 12, 18, 8);
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    kiwi = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankName: 'YES BANK',
      bankCode: 'YESBNK',
      last4: '4417',
      billDueDay: 18,
    );
    primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    inbox = CaptureInboxEngine(db, ledger, clock: () => now);
    bills = CardBills(ledger, inbox, clock: () => now);
  });

  tearDown(() => db.close());

  group('billDueIn', () {
    test('uses the last day of a short month', () {
      expect(billDueIn(31, 2027, 2), DateTime(2027, 2, 28));
      expect(billDueIn(30, 2028, 2), DateTime(2028, 2, 29));
      expect(billDueIn(18, 2026, 13), DateTime(2027, 1, 18));
      expect(billDueIn(18, 2027, 0), DateTime(2026, 12, 18));
    });
  });

  group('the bill', () {
    test('is the card\'s expenses from the last due date to the day before this one, refunds taken off', () async {
      await spend(999, DateTime(2026, 11, 17, 21)); // the bill before
      await spend(500, DateTime(2026, 11, 18, 10)); // the first day
      final returned = await spend(1070, DateTime(2026, 11, 30, 13));
      await ledger.recordRefund(
        originalId: returned,
        amountPaise: 20000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: DateTime(2026, 12, 2, 11),
      );
      await spend(260, DateTime(2026, 12, 17, 22)); // the last day
      await spend(777, DateTime(2026, 12, 18, 7)); // the next bill
      await spend(650, DateTime(2026, 12, 1, 9), on: primary); // another account

      final b = await bill();
      expect(b.due, DateTime(2026, 12, 18));
      expect(b.from, DateTime(2026, 11, 18));
      expect(b.lastDay, DateTime(2026, 12, 17));
      expect(b.totalPaise, 163000);
      expect(b.paidPaise, 0);
      expect(b.isPaid, isFalse);
    });

    test('is paid by the card\'s "payment received" messages since the last due date, each counted once', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      await cardSays(300, DateTime(2026, 11, 18, 12)); // paid the bill before, on its due date
      await cardSays(1060, DateTime(2026, 12, 10, 19));
      await appSays(1060, DateTime(2026, 12, 10, 19, 1)); // the same payment, from the app
      final b = await bill();
      expect(b.paidPaise, 106000);
      expect(b.leftPaise, 48000);

      await cardSays(480, DateTime(2026, 12, 17, 9));
      expect((await bill()).isPaid, isTrue);
    });

    test('counts a payment dismissed in the Review Inbox, but not one deleted', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      await cardSays(1060, DateTime(2026, 12, 10, 19));
      final item = (await inbox.view()).items.single;
      await inbox.dismiss(item.id);
      expect((await bill()).paidPaise, 106000);
      await inbox.restore(item.id);
      await inbox.deleteItem(item.id);
      expect((await bill()).paidPaise, 0);
    });

    test('a card without a due day has none', () async {
      await ledger.addAccount(kind: AccountKind.creditCard, name: 'Amber', bankCode: 'RBLBNK', last4: '1200');
      expect((await bills.nextBills()).map((b) => b.card.nickname), ['Kiwi']);
    });

    test('the next bill once today\'s due date has passed', () async {
      now = DateTime(2026, 12, 19, 8);
      final b = await bill();
      expect(b.due, DateTime(2027, 1, 18));
      expect(b.from, DateTime(2026, 12, 18));
    });
  });

  group('the due-day notification (A8)', () {
    test('says the bill, the card and the days', () async {
      await spend(11740, DateTime(2026, 12, 1, 10));
      final notice = billNotice(await bill())!;
      expect(notice.accountId, kiwi);
      expect(notice.date, '2026-12-18');
      expect(notice.minute, 9 * 60);
      expect(notice.title, 'Kiwi bill is due today · ₹11,740');
      expect(notice.text, 'Your expenses on YES BANK ••4417 from 18 Nov to 17 Dec. Pay it in your bank or card app.');
    });

    test('says what is left when part is paid', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      await cardSays(1060, DateTime(2026, 12, 10, 19));
      final notice = billNotice(await bill())!;
      expect(notice.title, 'Kiwi bill is due today · ₹480 left');
      expect(notice.text, 'You paid ₹1,060 of ₹1,540, your expenses on YES BANK ••4417 from 18 Nov to 17 Dec.');
    });

    test('none when paid, or with nothing to pay', () async {
      expect(billNotice(await bill()), isNull);
      await spend(500, DateTime(2026, 12, 1, 10));
      await cardSays(500, DateTime(2026, 12, 10, 19));
      expect(billNotice(await bill()), isNull);
    });
  });

  group('BillReminders', () {
    test('sends each bill, and takes it away once it is paid', () async {
      final platform = FakeJourneyPlatform();
      final reminders = BillReminders(platform, bills, ledger, inbox);
      await spend(1540, DateTime(2026, 12, 1, 10));
      await reminders.refresh();
      expect(platform.billsSynced.last.single.title, 'Kiwi bill is due today · ₹1,540');

      // Nothing new: nothing sent again.
      await reminders.refresh();
      expect(platform.billsSynced, hasLength(1));

      await cardSays(1540, DateTime(2026, 12, 10, 19));
      await reminders.refresh();
      expect(platform.billsSynced.last, isEmpty);
    });

    test('sends nothing where there is no Kotlin', () async {
      final platform = FakeJourneyPlatform()..isAvailable = false;
      await spend(1540, DateTime(2026, 12, 1, 10));
      await BillReminders(platform, bills, ledger, inbox).refresh();
      expect(platform.billsSynced, isEmpty);
    });
  });
}
