import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/payment_notices.dart';
import 'package:loopd/core/capture_inbox/repayment_matches.dart';
import 'package:loopd/core/card_bills/card_bills.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/card_bill_setting.dart';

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
    bills = CardBills(ledger, inbox, clock: () => now, paid: CardBillsPaidStore(db));
  });

  tearDown(() => db.close());

  test('a bill says what the one before it came to, its late refunds taken off', () async {
    await spend(900, DateTime(2026, 10, 10, 9)); // two bills before
    final shoes = await spend(2000, DateTime(2026, 11, 2, 9));
    await spend(500, DateTime(2026, 11, 20, 9));
    expect((await bill()).lastTotalPaise, 200000);
    await ledger.recordRefund(
      originalId: shoes,
      amountPaise: 30000,
      method: PaymentMethod.creditCard,
      destinationAccountId: kiwi,
      occurredAt: DateTime(2026, 11, 21, 9),
    );
    expect((await bill()).lastTotalPaise, 170000, reason: 'the last bill, still owed, took it');
  });

  group('billDueIn', () {
    test('uses the last day of a short month', () {
      expect(billDueIn(31, 2027, 2), DateTime(2027, 2, 28));
      expect(billDueIn(30, 2028, 2), DateTime(2028, 2, 29));
      expect(billDueIn(18, 2026, 13), DateTime(2027, 1, 18));
      expect(billDueIn(18, 2027, 0), DateTime(2026, 12, 18));
    });
  });

  group('the bill', () {
    test('is the card\'s expenses from the last billing date to the day before this one, refunds taken off', () async {
      await spend(999, DateTime(2026, 11, 17, 21)); // the bill before
      await spend(777, DateTime(2026, 11, 18, 10)); // the last billing date, the first day
      await spend(500, DateTime(2026, 11, 19, 10));
      final returned = await spend(1070, DateTime(2026, 11, 30, 13));
      await ledger.recordRefund(
        originalId: returned,
        amountPaise: 20000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: DateTime(2026, 12, 2, 11),
      );
      await spend(260, DateTime(2026, 12, 18, 7)); // the billing date: the next bill's
      await spend(650, DateTime(2026, 12, 1, 9), on: primary); // another account

      final b = await bill();
      expect(b.due, DateTime(2026, 12, 18));
      expect(b.from, DateTime(2026, 11, 18));
      expect(b.lastDay, DateTime(2026, 12, 17));
      expect(b.totalPaise, 214700);
      expect(b.paidPaise, 0);
      expect(b.isPaid, isFalse);
    });

    group('a refund that comes after the bill is made (owner, 31 Dec 2026)', () {
      final made = DateTime(2026, 12, 18);
      final running = DateTime(2027, 1, 18);
      late String bought;

      Future<void> refund(int rupees, DateTime at, {String? of}) => ledger.recordRefund(
        originalId: of ?? bought,
        amountPaise: rupees * 100,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: at,
      );
      Future<CardBill> on(DateTime due) async => (await bills.billDue((await ledger.getAccount(kiwi))!, due))!;

      setUp(() async {
        now = DateTime(2026, 12, 28, 18);
        await ledger.saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false, billDueDay: 18, payDays: (days: 18));
        bought = await spend(1540, DateTime(2026, 12, 10, 10));
        await spend(900, DateTime(2026, 12, 20, 10));
      });

      test('comes off that bill while it is owed, so the smaller payment pays it in full', () async {
        await refund(400, DateTime(2026, 12, 26, 12));
        final owing = (await bills.todayBills()).single.bill;
        expect((owing.totalPaise, owing.leftPaise), (114000, 114000));
        expect((await bills.nextBills()).single.leftPaise, 114000, reason: 'its notification asks for the same');

        await cardSays(1140, DateTime(2026, 12, 27, 9));
        await bills.syncAdjustments();
        expect(await bills.todayBills(), isEmpty, reason: 'nothing is left to pay, and nothing was paid beyond it');
        expect((await on(made)).totalPaise, 114000);
        expect(((await on(running)).totalPaise, (await on(running)).paidPaise), (90000, 0));
        // Spending still falls in the month of the purchase, as before.
        expect((await ledger.spending(DateTime(2026, 12), DateTime(2027))).totalPaise, 244000 - 40000);
      });

      test('comes off the next bill once that one is paid', () async {
        await cardSays(1540, DateTime(2026, 12, 22, 9));
        await refund(400, DateTime(2026, 12, 26, 12));
        expect((await on(made)).totalPaise, 154000);
        expect((await on(running)).totalPaise, 50000);
        expect(await bills.todayBills(), isEmpty);
      });

      test('beyond what is still owed, the rest comes off the next bill', () async {
        await cardSays(1340, DateTime(2026, 12, 22, 9));
        await refund(450, DateTime(2026, 12, 26, 12));
        expect((await on(made)).totalPaise, 134000);
        expect((await on(running)).totalPaise, 65000);
        expect(await bills.todayBills(), isEmpty);
      });

      test('for something bought since, it stays with its own bill', () async {
        final later = await spend(300, DateTime(2026, 12, 21, 10));
        await refund(300, DateTime(2026, 12, 26, 12), of: later);
        expect(((await on(made)).totalPaise, (await on(running)).totalPaise), (154000, 90000));
      });

      test('a bill marked as paid takes only the ones before its last payment', () async {
        await refund(400, DateTime(2026, 12, 24, 12));
        await cardSays(1100, DateTime(2026, 12, 25, 9));
        await bills.markPaid((await bills.todayBills()).single.bill);
        await refund(250, DateTime(2026, 12, 26, 12));
        expect(((await on(made)).totalPaise, (await on(running)).totalPaise), (114000, 65000));
        expect(await bills.todayBills(), isEmpty);
      });

      test('is listed inside its expense, or by itself on a bill without it', () async {
        await refund(400, DateTime(2026, 12, 19, 12));
        await cardSays(1140, DateTime(2026, 12, 22, 9));
        await refund(250, DateTime(2026, 12, 26, 12));
        final first = await on(made);
        expect((first.entries.length, first.listed.single.id), (2, bought));
        expect(first.listed.single.refundedPaise, 65000);
        final next = await on(running);
        expect([for (final entry in next.listed) entry.isRefund], [true, false]);
        expect(next.totalPaise, 65000);
      });
    });

    test("the bank's refund message waits as a refund on the card, and never pays its bill", () async {
      now = DateTime(2026, 12, 27, 18);
      await spend(1540, DateTime(2026, 12, 10, 10));
      await inbox.ingest([
        IncomingSms(
          address: 'AX-YESBNK-S',
          body:
              'An amount of INR 512.40 received on your YES BANK Credit Card ending 4417 from UPI RF 633400000002 on '
              '26-12-26. Current Total Amount Due is INR 1540.00 and Min Amount Due INR 250 due on 05-01-27. '
              '- YES BANK LTD',
          receivedAt: DateTime(2026, 12, 26, 17),
        ),
      ]);
      final item = (await inbox.view()).items.single;
      expect((item.kind, item.accountId, item.amountPaise), (InboxKind.moneyIn, kiwi, 51240));
      expect(item.state, InboxState.notSpending);
      expect(mayBeLending(item), isFalse);
      final card = (await ledger.accounts(AccountKind.creditCard)).single;
      expect((await bills.billDue(card, DateTime(2027, 1, 18)))!.paidPaise, 0);
    });

    test('is paid by the card\'s "payment received" messages from the last billing date, each counted once', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      // On the last billing date: not on that day's statement, so this bill's
      // (owner, 13 Dec 2026).
      await cardSays(315, DateTime(2026, 11, 18, 12));
      await cardSays(1060, DateTime(2026, 12, 10, 19));
      await appSays(1060, DateTime(2026, 12, 10, 19, 1)); // the same payment, from the app
      final b = await bill();
      expect(b.paidPaise, 137500);
      expect(b.leftPaise, 16500);

      await cardSays(165, DateTime(2026, 12, 17, 9));
      expect((await bill()).isPaid, isTrue);
    });

    test("a payment on the billing date is the next bill's, as on the bank's statement (owner, 13 Dec 2026)", () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      await cardSays(1540, DateTime(2026, 12, 18, 7));
      final made = await bills.billDue((await ledger.accounts(AccountKind.creditCard)).single, DateTime(2026, 12, 18));
      expect(made!.paidPaise, 0, reason: 'the bill of 18 Dec does not count it');
      now = DateTime(2026, 12, 19, 8);
      final next = await bills.billDue((await ledger.accounts(AccountKind.creditCard)).single, DateTime(2027, 1, 18));
      expect(next!.paidPaise, 0, reason: 'it pays what the bill of 18 Dec left first');
      expect(await bills.todayBills(), isEmpty, reason: 'so the bill of 18 Dec is paid, not overdue');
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

    test("a spend on the billing date is the next bill's, as on the bank's statement (owner, 13 Dec 2026)", () async {
      now = DateTime(2026, 12, 19, 8);
      await spend(350, DateTime(2026, 12, 17, 21));
      await spend(1030, DateTime(2026, 12, 18, 14));
      await spend(400, DateTime(2026, 12, 19, 7));
      expect((await bill()).totalPaise, 143000, reason: 'the bill of 18 Jan: 18 Dec to 17 Jan');
      expect(
        (await bills.billDue(
          (await ledger.accounts(AccountKind.creditCard)).single,
          DateTime(2026, 12, 18),
        ))!.totalPaise,
        35000,
        reason: 'the bill of 18 Dec: 18 Nov to 17 Dec',
      );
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
      expect(notice.minute, 11 * 60 + 30);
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

    test('takes the notification away when the bill is marked as paid', () async {
      final platform = FakeJourneyPlatform();
      final reminders = BillReminders(platform, bills, ledger, inbox)..start();
      addTearDown(reminders.stop);
      await spend(1540, DateTime(2026, 12, 1, 10));
      await reminders.refresh();
      expect(platform.billsSynced.last, hasLength(1));
      await bills.markPaid(await bill());
      await pumpEventQueue();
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

  group("Today's bills (B1 to B4)", () {
    Future<List<TodayBill>> shown() => bills.todayBills();

    test('due tomorrow, then due today, with how many expenses; none 2 days before', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      await spend(500, DateTime(2026, 12, 2, 10));
      now = DateTime(2026, 12, 16, 8);
      expect(await shown(), isEmpty);
      now = DateTime(2026, 12, 17, 8);
      final tomorrow = (await shown()).single;
      expect((tomorrow.state, tomorrow.daysLeft), (TodayBillState.dueTomorrow, 1));
      expect((tomorrow.bill.totalPaise, tomorrow.bill.expenses), (204000, 2));
      now = DateTime(2026, 12, 18, 8);
      expect((await shown()).single.state, TodayBillState.dueToday);
    });

    test('part paid shows as soon as a payment comes, with when; paid in full, it goes', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 16, 8);
      await cardSays(1060, DateTime(2026, 12, 15, 19));
      final part = (await shown()).single;
      expect(part.state, TodayBillState.partPaid);
      expect((part.bill.paidPaise, part.bill.leftPaise), (106000, 48000));
      expect(part.bill.lastPaidAt?.day, 15);
      await cardSays(480, DateTime(2026, 12, 16, 7));
      expect(await shown(), isEmpty);
    });

    test('a card with nothing to pay shows nothing', () async {
      now = DateTime(2026, 12, 18, 8);
      expect(await shown(), isEmpty);
    });

    test('not paid by its due date, it is overdue until a payment comes', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 20, 8);
      final late = (await shown()).single;
      expect((late.state, late.daysLeft), (TodayBillState.overdue, -2));
      expect((late.bill.due, late.bill.leftPaise), (DateTime(2026, 12, 18), 154000));

      await cardSays(1060, DateTime(2026, 12, 20, 7));
      expect((await shown()).single.bill.leftPaise, 48000, reason: 'part paid late, still overdue');
      await cardSays(480, DateTime(2026, 12, 20, 7, 30));
      expect(await shown(), isEmpty);
    });

    test('a late payment pays the last bill, not the next one too', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 20, 8);
      await cardSays(1540, DateTime(2026, 12, 20, 7));
      await spend(500, DateTime(2027, 1, 5, 10));
      now = DateTime(2027, 1, 17, 8);
      final next = (await shown()).single;
      expect(next.state, TodayBillState.dueTomorrow);
      expect((next.bill.totalPaise, next.bill.paidPaise), (50000, 0));
      // The notification says the same.
      expect(billNotice((await bills.nextBills()).single)!.title, 'Kiwi bill is due today · ₹500');
    });

    test('the next bill takes the place of one still overdue', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      await spend(500, DateTime(2027, 1, 5, 10));
      now = DateTime(2027, 1, 10, 8);
      expect((await shown()).single.state, TodayBillState.overdue);
      now = DateTime(2027, 1, 17, 8);
      final next = (await shown()).single;
      expect((next.state, next.bill.due), (TodayBillState.dueTomorrow, DateTime(2027, 1, 18)));
    });

    test('marked as paid, an overdue bill goes, and nothing of it carries into the next (owner, 9 Dec 2026)', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 20, 8);
      final late = (await shown()).single;
      expect(late.state, TodayBillState.overdue);

      await bills.markPaid(late.bill);
      expect(await shown(), isEmpty);
      await bills.unmarkPaid(late.bill);
      expect((await shown()).single.state, TodayBillState.overdue, reason: 'Undo brings it back');
      await bills.markPaid(late.bill);

      // The next bill: its payment pays it, not the bill marked as paid.
      await spend(500, DateTime(2027, 1, 5, 10));
      await cardSays(500, DateTime(2027, 1, 10, 19));
      now = DateTime(2027, 1, 17, 8);
      expect(await shown(), isEmpty);
      expect((await bill()).isPaid, isTrue);
    });

    test('marked as paid before its day, a bill is never shown', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 17, 8);
      await bills.markPaid((await shown()).single.bill);
      expect(await shown(), isEmpty);
      now = DateTime(2026, 12, 20, 8);
      expect(await shown(), isEmpty, reason: 'and never overdue');
    });

    test('the stream works them out again after a change', () async {
      now = DateTime(2026, 12, 17, 8);
      final seen = <List<TodayBill>>[];
      final watching = bills.watchTodayBills().listen(seen.add);
      addTearDown(watching.cancel);
      await pumpEventQueue();
      expect(seen.last, isEmpty);
      await spend(1540, DateTime(2026, 12, 1, 10));
      await pumpEventQueue();
      expect(seen.last.single.state, TodayBillState.dueTomorrow);
      await bills.markPaid(seen.last.single.bill);
      await pumpEventQueue();
      expect(seen.last, isEmpty, reason: 'marked as paid');
    });
  });

  group('a card with a due date (round 39, owner, 13 Dec 2026)', () {
    Future<List<TodayBill>> shown() => bills.todayBills();

    setUp(() async {
      // Billing date the 18th; due 18 days later, so the 18 Dec bill is due 5 Jan.
      await ledger.saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false, billDueDay: 18, payDays: (days: 18));
      await spend(1540, DateTime(2026, 12, 1, 10));
    });

    test(
      'paid less (cashback) and the rest marked as paid: the payment stays with that bill (owner, 19 Dec 2026)',
      () async {
        // The 18 Dec bill is ₹1540; the card's cashback means ₹1510 is paid.
        await cardSays(1510, DateTime(2026, 12, 20, 1, 8));
        now = DateTime(2026, 12, 20, 8);
        final owing = (await shown()).single;
        expect((owing.bill.due, owing.bill.leftPaise), (DateTime(2026, 12, 18), 3000));
        await bills.markPaid(owing.bill);
        expect(await shown(), isEmpty);

        // A spend on the next bill: the ₹1510 is not paid beyond it.
        await spend(265, DateTime(2026, 12, 21, 13));
        now = DateTime(2026, 12, 21, 14);
        await bills.syncAdjustments();
        expect(await shown(), isEmpty);
        final next = await bills.billDue((await ledger.accounts(AccountKind.creditCard)).single, DateTime(2027, 1, 18));
        expect((next!.totalPaise, next.paidPaise, next.extraPaise), (26500, 0, 0));
        expect(await inbox.waitingBillAdjustment(kiwi, DateTime(2027, 1, 18)), isNull);
      },
    );

    test('marked as paid, a bill takes no payment made after its due date', () async {
      now = DateTime(2026, 12, 19, 8);
      await bills.markPaid((await shown()).single.bill);
      await spend(380, DateTime(2027, 1, 7, 10));
      await cardSays(380, DateTime(2027, 1, 8, 19));
      now = DateTime(2027, 1, 9, 8);
      final next = await bills.billDue((await ledger.accounts(AccountKind.creditCard)).single, DateTime(2027, 1, 18));
      expect((next!.totalPaise, next.paidPaise), (38000, 38000));
    });

    test('its bill shows from the day after the billing date, due on the due date', () async {
      now = DateTime(2026, 12, 17, 8);
      expect(await shown(), isEmpty, reason: 'not made yet');
      now = DateTime(2026, 12, 18, 8);
      expect(await shown(), isEmpty, reason: 'made tonight');
      now = DateTime(2026, 12, 19, 8);
      final ready = (await shown()).single;
      expect((ready.state, ready.daysLeft), (TodayBillState.billed, 17));
      expect(
        (ready.bill.from, ready.bill.lastDay, ready.bill.payBy),
        (DateTime(2026, 11, 18), DateTime(2026, 12, 17), DateTime(2027, 1, 5)),
      );
      expect(ready.bill.totalPaise, 154000);
      now = DateTime(2027, 1, 4, 8);
      expect((await shown()).single.state, TodayBillState.dueTomorrow);
      now = DateTime(2027, 1, 5, 8);
      expect((await shown()).single.state, TodayBillState.dueToday);
    });

    test('it is overdue only after the due date', () async {
      now = DateTime(2027, 1, 6, 8);
      final late = (await shown()).single;
      expect((late.state, late.daysLeft, late.bill.leftPaise), (TodayBillState.overdue, -1, 154000));
    });

    test('a payment after the billing date pays it: part, then all', () async {
      now = DateTime(2026, 12, 22, 8);
      await cardSays(1060, DateTime(2026, 12, 22, 7));
      final part = (await shown()).single;
      expect((part.state, part.bill.paidPaise, part.bill.leftPaise), (TodayBillState.partPaid, 106000, 48000));
      await cardSays(480, DateTime(2026, 12, 22, 7, 30));
      expect(await shown(), isEmpty);
    });

    test('its notification comes on the due date, then moves to the next bill once it is paid', () async {
      now = DateTime(2026, 12, 19, 8);
      final due = (await bills.nextBills()).single;
      expect(due.due, DateTime(2026, 12, 18));
      final notice = billNotice(due)!;
      expect((notice.date, notice.title), ('2027-01-05', 'Kiwi bill is due today · ₹1,540'));
      expect(notice.text, 'Your expenses on YES BANK ••4417 from 18 Nov to 17 Dec. Pay it in your bank or card app.');
      await cardSays(1540, DateTime(2026, 12, 19, 7));
      expect((await bills.nextBills()).single.due, DateTime(2027, 1, 18));
    });

    test('before its billing date the notification is for the bill running now, on its due date', () async {
      await spend(200, DateTime(2026, 11, 10, 10));
      await cardSays(200, DateTime(2026, 11, 20, 10));
      now = DateTime(2026, 12, 10, 8);
      final notice = billNotice((await bills.nextBills()).single)!;
      expect((notice.date, notice.title), ('2027-01-05', 'Kiwi bill is due today · ₹1,540'));
    });

    test('the ledger keeps it within 1 to 27 days, for cards only, and clears it with the billing date', () async {
      Future<int?> payDays() async => (await ledger.accounts(AccountKind.creditCard)).single.billPayDays;
      expect(await payDays(), 18);
      await ledger.saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false, billDueDay: 18);
      expect(await payDays(), 18, reason: 'left out, it stays');
      await expectLater(
        ledger.saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false, billDueDay: 18, payDays: (days: 28)),
        throwsA(isA<LedgerException>()),
      );
      await expectLater(
        ledger.saveAccountDetails(primary, nickname: 'Primary', isDefault: false, payDays: (days: 5)),
        throwsA(isA<LedgerException>()),
      );
      await ledger.saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false);
      expect(await payDays(), isNull, reason: 'no billing date, no due date');
    });
  });

  group('paid more (B5, B6)', () {
    Future<InboxItem?> waiting(DateTime billed) => inbox.waitingBillAdjustment(kiwi, billed);

    test('paid before the billing date beyond the expenses: an adjustment waits, under Bills', () async {
      await spend(11740, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 16, 20);
      await cardSays(12050, DateTime(2026, 12, 16, 19));
      expect(await bills.syncAdjustments(), isTrue);
      final item = (await waiting(DateTime(2026, 12, 18)))!;
      expect(item.isBillAdjustment, isTrue);
      expect((item.amountPaise, item.accountId, item.method), (31000, kiwi, PaymentMethod.creditCard));
      expect(
        (item.payee, item.categoryId, item.state),
        ('Kiwi card bill adjustment', billsCategoryId, InboxState.ready),
      );
      expect(item.body, 'You paid ₹12,050; your expenses from 18 Nov to 17 Dec come to ₹11,740.');
      expect(await bills.syncAdjustments(), isFalse, reason: 'kept once');

      final shown = (await bills.todayBills()).single;
      expect((shown.state, shown.bill.extraPaise, shown.adjustment?.id), (TodayBillState.paidMore, 31000, item.id));

      // Looks Good: a spend on the card, in this bill, so it is paid.
      await inbox.confirm(item.id);
      expect(await bills.syncAdjustments(), isFalse);
      expect(await bills.todayBills(), isEmpty);
      expect((await bill()).totalPaise, 1205000);
    });

    test('paid after the billing date with fees: the extra is the last bill\'s, not part of the next', () async {
      await spend(1540, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 20, 9);
      await cardSays(1600, DateTime(2026, 12, 19, 19));
      await bills.syncAdjustments();
      final item = (await waiting(DateTime(2026, 12, 18)))!;
      expect(item.amountPaise, 6000);
      expect(item.occurredAt, DateTime(2026, 12, 17, 23, 59), reason: 'on the bill\'s last day, within it');
      expect(await waiting(DateTime(2027, 1, 18)), isNull);
      expect((await bill()).paidPaise, 0, reason: 'the next bill is not part paid');
      expect((await bills.todayBills()).single.state, TodayBillState.paidMore);

      await inbox.confirm(item.id);
      await bills.syncAdjustments();
      expect(await bills.todayBills(), isEmpty, reason: 'paid in full, nothing overdue');
    });

    test('while it waits it follows the bill, and goes when the extra does', () async {
      await spend(11740, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 16, 20);
      await cardSays(12050, DateTime(2026, 12, 16, 19));
      await bills.syncAdjustments();
      await spend(100, DateTime(2026, 12, 17, 10));
      await bills.syncAdjustments();
      expect((await waiting(DateTime(2026, 12, 18)))!.amountPaise, 21000);
      await spend(210, DateTime(2026, 12, 17, 11));
      expect(await bills.syncAdjustments(), isTrue);
      expect(await waiting(DateTime(2026, 12, 18)), isNull);
    });

    test('dismissed, it stays dismissed and the bill is paid', () async {
      await spend(11740, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 16, 20);
      await cardSays(12050, DateTime(2026, 12, 16, 19));
      await bills.syncAdjustments();
      await inbox.dismiss((await waiting(DateTime(2026, 12, 18)))!.id);
      expect(await bills.syncAdjustments(), isFalse);
      expect(await waiting(DateTime(2026, 12, 18)), isNull);
      expect(await bills.todayBills(), isEmpty);
    });

    test('none for a bill with no expenses: the payment was for a bill Loopd never saw', () async {
      now = DateTime(2026, 12, 16, 20);
      await cardSays(5000, DateTime(2026, 12, 16, 19));
      expect(await bills.syncAdjustments(), isFalse);
      expect(await waiting(DateTime(2026, 12, 18)), isNull);
    });

    test('none for a bill marked as paid', () async {
      await spend(11740, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 16, 20);
      await bills.markPaid(await bill());
      await cardSays(12050, DateTime(2026, 12, 16, 19));
      expect(await bills.syncAdjustments(), isFalse);
    });

    test('its notification asks to check the bill, with Dismiss (B6), and it is announced', () async {
      await spend(11740, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 16, 20);
      await cardSays(12050, DateTime(2026, 12, 16, 19));
      final before = DateTime(2026, 12, 16, 19, 30).toUtc().millisecondsSinceEpoch;
      await bills.syncAdjustments();
      final item = (await waiting(DateTime(2026, 12, 18)))!;
      expect((await inbox.detectedAfter(before)).ids, contains(item.id));
      final cards = await ledger.accounts(AccountKind.creditCard);
      final notice = noticesOf(
        await inbox.view(),
        accounts: {for (final card in cards) card.id: card},
        categories: const {},
      ).singleWhere((notice) => notice.itemIds.contains(item.id)).notice;
      expect(notice.title, 'Kiwi bill paid: ₹310 more than your expenses');
      expect(notice.text, 'You paid ₹12,050; your expenses from 18 Nov to 17 Dec come to ₹11,740.');
      expect(notice.status, 'Check your bill for GST, a fee or a missed expense.');
      expect((notice.tone, notice.answer), (NoticeTone.review, NoticeAction.dismiss));
    });

    test('matching cards again leaves it on its card, and Today\'s payments to confirm leave it out', () async {
      await spend(11740, DateTime(2026, 12, 1, 10));
      now = DateTime(2026, 12, 16, 20);
      await cardSays(12050, DateTime(2026, 12, 16, 19));
      await bills.syncAdjustments();
      await inbox.rematch();
      expect((await waiting(DateTime(2026, 12, 18)))!.accountId, kiwi);
      final view = await inbox.view();
      expect(view.items.where((item) => item.isBillAdjustment), hasLength(1));
      expect(view.withoutBillAdjustments().items.where((item) => item.isBillAdjustment), isEmpty);
    });
  });
}
