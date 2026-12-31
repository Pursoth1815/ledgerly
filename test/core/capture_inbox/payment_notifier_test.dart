import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/background/background_job.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/payment_notifier.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/notice_setting.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';

import '../../support/fake_notice_api.dart';

/// Payment notifications (screens N1 to N5; owner, 30 Nov 2026). All
/// messages are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late FakeNoticeApi api;
  late PaymentNotifier notifier;
  late String kiwi;
  late DateTime now;

  IncomingSms sms(String address, String body) => IncomingSms(address: address, body: body, receivedAt: now);
  IncomingSms tea(int rupees, {String shop = 'CHAI KINGS'}) => sms(
    'AX-YESBNK-S',
    'INR $rupees.00 spent on YES BANK Card X4417 @UPI_$shop 14-11-2026 10:39:21 am. Avl Lmt INR 1,000.00',
  );
  IncomingSms moneyOut(int ref) =>
      sms('VM-FEDBNK-S', 'Rs 150.00 debited from your A/c XX2210 to VPA asha@okaxis. UPI Ref No 63340000000$ref');
  IncomingSms moneyIn(int ref) =>
      sms('AD-HDFCBK-S', 'Rs 150.00 credited to A/c XX8124 from VPA asha@okaxis. UPI Ref No 63340000007$ref');

  Future<int> live() async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM ledger_transactions WHERE deleted_at IS NULL').getSingle())
          .read<int>('n');

  /// Reads [messages] a minute after whatever came before, and announces.
  Future<void> receive(List<IncomingSms> Function() messages, {bool onScreen = false}) async {
    now = now.add(const Duration(minutes: 1));
    await inbox.ingest(messages());
    await notifier.announce(isOnScreen: () => onScreen);
  }

  Future<void> remember(String category) async {
    await inbox.ingest([tea(90)]);
    final item = (await inbox.pending()).single;
    await inbox.confirm(
      item.id,
      expense: InboxExpense(
        amountPaise: item.amountPaise,
        method: PaymentMethod.creditCard,
        fundingAccountId: kiwi,
        categoryId: category,
        occurredAt: item.occurredAt,
        merchant: item.payee,
      ),
    );
  }

  PaymentNotice only() => api.showing.values.single;
  NoticeCommand tap(NoticeAction action, [PaymentNotice? notice]) {
    final on = notice ?? only();
    // Kotlin takes it away at once.
    api.showing.remove(on.id);
    return NoticeCommand(action, on.id, on.version);
  }

  setUp(() async {
    now = DateTime(2026, 11, 14, 11);
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
    await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '8124');
    inbox = CaptureInboxEngine(db, ledger, clock: () => now);
    api = FakeNoticeApi();
    notifier = PaymentNotifier(api, inbox, ledger, NoticeSettingStore(db), clock: () => now);
    await notifier.start();
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  group('what it says', () {
    test('a new shop is orange, and has no Looks Good to save it', () async {
      await receive(() => [tea(240)]);
      expect(only().tone, NoticeTone.review);
      expect(only().title, startsWith('₹240 · '));
      expect(only().text, 'Kiwi ••4417 · Credit Card');
      expect(only().status, 'New shop · pick a category');
      expect(await notifier.act(tap(NoticeAction.looksGood)), isFalse);
      expect(await live(), 0);
    });

    test('its next payment is green, with only the category', () async {
      await remember('category-snacks');
      await receive(() => [tea(180)]);
      expect(only().tone, NoticeTone.ready);
      expect(only().status, 'Snacks');
    });

    test('Misc never makes it green', () async {
      await remember(miscCategoryId);
      await receive(() => [tea(180)]);
      expect(only().tone, NoticeTone.review);
      expect(only().status, 'Pick a category');
    });

    test('a category that was deleted does not make it green', () async {
      final mine = await ledger.addCategory(name: 'Tea', colour: 14, icon: 'phone');
      await remember(mine);
      await ledger.deleteCategories([mine]);
      await receive(() => [tea(180)]);
      expect(only().tone, NoticeTone.review);
    });

    test('money in and ATM cash say they are not spending', () async {
      await receive(() => [moneyIn(1), sms('VM-FEDBNK-S', 'Rs 2000.00 withdrawn at ATM from your A/c XX2210')]);
      final byTone = {for (final notice in api.showing.values) notice.tone: notice};
      expect(byTone[NoticeTone.moneyIn]!.title, '₹150 · Money received');
      expect(byTone[NoticeTone.moneyIn]!.text, 'Savings ••8124');
      expect(byTone[NoticeTone.cash]!.title, '₹2,000 · ATM cash');
      expect(byTone.values.map((notice) => notice.status).toSet(), {'Not spending'});
    });

    test('a card bill with only the bank SMS asks which card', () async {
      await receive(
        () => [sms('AD-FEDBNK-S', 'Rs 8,240.00 debited from your A/c XX2210 via UPI to Kiwi Credit on 14-11-2026.')],
      );
      expect(only().tone, NoticeTone.review);
      expect(only().title, '₹8,240 · Card bill?');
      expect(only().text, 'Primary ••2210');
      expect(only().status, 'Which card?');
    });

    test('a card bill told by the card and by Kiwi is one notification, announced once', () async {
      IncomingSms card() => sms(
        'AX-YESBNK-S',
        'Payment of INR 8,240.00 has been received on your YES BANK Credit Card X4417 on 14-11-2026.',
      );
      IncomingSms app() => sms(
        'AX-KIWIAP-S',
        'Your YES Bank Credit Card XXXX-4417 bill of Rs. 8240.0 has been successfully paid via Kiwi.',
      );
      for (final order in [
        [card, app],
        [app, card],
      ]) {
        await receive(() => [order.first()]);
        final first = only();
        expect((first.tone, first.title), (NoticeTone.cardBill, '₹8,240 · Card bill paid'));
        expect((first.text, first.status), ('Kiwi ••4417', 'Not spending'));
        api.announced.clear();
        await receive(() => [order.last()]);
        expect(api.announced, isEmpty);
        // The button shown first still works, and takes both.
        expect(await notifier.act(tap(NoticeAction.dismiss, first)), isTrue);
        expect(await inbox.pending(), isEmpty);
        expect(api.showing, isEmpty);
        await db.delete(db.captureDrafts).go();
      }
    });

    test('sent to your own name asks if it is you', () async {
      await ProfileNameStore(db).save('Asha');
      await receive(
        () => [
          sms('AD-HDFCBK-S', 'Sent Rs.150.00 from A/c *8124 on 14-11-26 to ASHA KUMAR.RRN 633400000009.Avl Bal Rs.1.'),
        ],
      );
      expect(only().title, '₹150 · Self transfer?');
      expect(only().text, 'Savings → ASHA KUMAR');
      expect(only().status, 'Is this you?');
      // It can be answered from the notification (owner, 3 Dec 2026).
      expect(only().answer, NoticeAction.selfTransfer);
    });

    test('only Is this you? has an answer on the notification', () async {
      // A payment that needs a category.
      await receive(() => [tea(180)]);
      expect(only().answer, isNull);
      await notifier.act(tap(NoticeAction.dismiss));
      await inbox.deleteItem((await inbox.pending()).single.id);
      // Only the amount matches: it may be a real payment.
      await receive(() => [moneyOut(1), moneyIn(2)]);
      expect(only().status, 'A self transfer, or a payment?');
      expect(only().answer, isNull);
    });
  });

  group('when it shows', () {
    test('what already waited the first time is never announced', () async {
      await inbox.ingest([tea(50)]);
      await NoticeSettingStore(db).saveSeenUntil(now.millisecondsSinceEpoch);
      await receive(() => [tea(240)]);
      expect(api.announced.single.title, startsWith('₹240'));
    });

    test('a first import is never announced', () async {
      now = now.add(const Duration(minutes: 1));
      await inbox.ingest([tea(240)], batch: 'import');
      expect(await notifier.announce(isOnScreen: () => false), 0);
      expect(api.showing, isEmpty);
    });

    test('nothing is announced while Loopd is on the screen, nor later', () async {
      await receive(() => [tea(240)], onScreen: true);
      now = now.add(const Duration(minutes: 1));
      await notifier.announce(isOnScreen: () => false);
      expect(api.announced, isEmpty);
    });

    test('what was seen in Loopd is not announced later', () async {
      now = now.add(const Duration(minutes: 1));
      await inbox.ingest([tea(240)]);
      await notifier.markSeen();
      await notifier.announce(isOnScreen: () => false);
      expect(api.announced, isEmpty);
    });

    test('each is announced once, and a swiped one stays gone', () async {
      await receive(() => [tea(240)]);
      api.swipe(only().id);
      await notifier.refresh();
      await receive(() => [tea(90, shop: 'OTHER SHOP')]);
      expect(api.announced, hasLength(2));
      expect(only().title, startsWith('₹90'));
    });

    test('a job cut short before it announced does so the next time', () async {
      now = now.add(const Duration(minutes: 1));
      await inbox.ingest([tea(240)]);
      now = now.add(const Duration(minutes: 5));
      await notifier.announce(isOnScreen: () => false);
      expect(api.announced, hasLength(1));
    });

    test('a clock set back does not keep it quiet', () async {
      await NoticeSettingStore(db).saveSeenUntil(now.add(const Duration(days: 30)).millisecondsSinceEpoch);
      await inbox.ingest([tea(240)]);
      await notifier.announce(isOnScreen: () => false);
      expect(api.announced, hasLength(1));
    });

    test('a long backlog announces only the newest', () async {
      await receive(() => [for (var i = 1; i <= 15; i++) tea(i, shop: 'SHOP ${String.fromCharCode(64 + i)}')]);
      expect(api.announced, hasLength(PaymentNotifier.maxAtOnce));
      expect(await inbox.pending(), hasLength(15));
    });
  });

  group('Loopd is opened (30 Nov 2026 bug)', () {
    test('every notification goes away, and the payments still wait', () async {
      await receive(() => [tea(240), tea(90, shop: 'OTHER SHOP')]);
      expect(api.showing, hasLength(2));
      now = now.add(const Duration(minutes: 1));
      await notifier.markSeen();
      expect(api.showing, isEmpty);
      expect(await inbox.pending(), hasLength(2));
      // Neither comes back with the next one.
      await receive(() => [tea(50, shop: 'THIRD SHOP')]);
      expect(only().title, startsWith('₹50'));
    });

    test('opened while one is being shown, it does not stay', () async {
      now = now.add(const Duration(minutes: 1));
      await inbox.ingest([tea(240)]);
      var checks = 0;
      // In the background when it starts, on the screen once it has shown it.
      await notifier.announce(isOnScreen: () => checks++ > 0);
      expect(api.announced, hasLength(1));
      expect(api.showing, isEmpty);
      expect(await inbox.pending(), hasLength(1));
    });

    test('a slower background job never moves what was seen back', () async {
      final store = NoticeSettingStore(db);
      final at = now.millisecondsSinceEpoch;
      await store.advanceSeenUntil(at, now: at);
      await store.advanceSeenUntil(at - 60000, now: at);
      expect(await store.seenUntil(), at);
      // Unless the clock was set back.
      await store.advanceSeenUntil(at - 60000, now: at - 30000);
      expect(await store.seenUntil(), at - 60000);
    });
  });

  test('a dispute settled in your favour is money back, never a payment (30 Nov 2026 bug)', () async {
    await receive(
      () => [
        sms(
          'AX-YESBNK-S',
          'Dear Cardmember, Dispute raised against your YES BANK Credit Card ending 4417 for transaction of '
              'INR 512.40 at UPI_STATE TRANSPORT IND merchant has been resolved in your favour. We have credited the '
              'disputed amount to your card account on 12-11-2026. Call 18000000000 for assistance.',
        ),
      ],
    );
    expect(only().title, '₹512.40 · Refund');
    // Review opens Add refund (30f): only a purchase, or the bill, takes it.
    expect((only().tone, only().status), (NoticeTone.review, 'Which purchase was it?'));
    expect(await notifier.act(NoticeCommand(NoticeAction.looksGood, only().id, only().version)), isFalse);
    await expectLater(inbox.confirm((await inbox.pending()).single.id), throwsA(isA<InboxException>()));
    expect(await live(), 0);
  });

  group('the same as the inbox', () {
    test('dealt with in Loopd, it goes away', () async {
      await receive(() => [tea(240)]);
      await inbox.deleteItem(only().id);
      await notifier.refresh();
      expect(api.showing, isEmpty);
    });

    test('marked as lent, it goes away', () async {
      await receive(() => [tea(240)]);
      await inbox.markLent(only().id);
      await notifier.refresh();
      expect(api.showing, isEmpty);
    });

    test('a second SMS turns a payment into one self transfer', () async {
      await receive(() => [moneyOut(1)]);
      final before = only();
      expect(before.tone, NoticeTone.review);
      await receive(() => [moneyIn(1)]);
      expect(only().id, before.id);
      expect(only().tone, NoticeTone.review);
      expect(only().title, '₹150 · Self transfer?');
      expect(only().text, 'Primary → Savings');
      // Updated, not announced again.
      expect(api.announced, hasLength(1));
    });

    test('the money-in one goes away when it becomes half of one', () async {
      await receive(() => [moneyIn(1)]);
      await receive(() => [moneyOut(1)]);
      expect(only().title, '₹150 · Self transfer?');
    });

    test('a sure self transfer is not announced, and clears what was', () async {
      IncomingSms arrived(int ref) =>
          sms('AD-HDFCBK-S', 'Rs 150.00 credited to A/c XX8124 on 14-11-26. UPI Ref No 63340000000$ref');
      await receive(() => [moneyOut(1), arrived(1)]);
      expect(api.showing, isEmpty);
      await receive(() => [moneyOut(2)]);
      expect(api.showing, hasLength(1));
      await receive(() => [arrived(2)]);
      expect(api.showing, isEmpty);
    });
  });

  group('its buttons', () {
    setUp(() async {
      await remember('category-snacks');
      await receive(() => [tea(180)]);
    });

    test('Looks Good saves what was shown, once', () async {
      final before = await live();
      final command = tap(NoticeAction.looksGood);
      expect(await notifier.act(command), isTrue);
      expect(await live(), before + 1);
      expect(api.showing, isEmpty);
      // The job may run twice.
      expect(await notifier.act(command), isFalse);
      expect(await live(), before + 1);
      expect(api.showing, isEmpty);
    });

    test('it never saves something other than what was shown', () async {
      final before = await live();
      final command = tap(NoticeAction.looksGood);
      // The card it was paid with was renamed, so it says something else now.
      final card = (await ledger.accounts(AccountKind.creditCard)).single;
      await ledger.saveAccountDetails(card.id, nickname: 'Other', isDefault: card.isDefault);
      expect(await notifier.act(command), isFalse);
      expect(await live(), before);
      expect(only().text, startsWith('Other'), reason: 'the current one is shown, so it never looks saved');
      expect(await notifier.act(tap(NoticeAction.looksGood)), isTrue);
      expect(await live(), before + 1);
    });

    test('an old one cannot save what became a self transfer', () async {
      await inbox.confirm((await inbox.pending()).single.id);
      await notifier.refresh();
      await receive(() => [moneyOut(1)]);
      final old = only();
      await receive(() => [moneyIn(1)]);
      final before = await live();
      for (final action in [NoticeAction.looksGood, NoticeAction.delete, NoticeAction.dismiss]) {
        expect(await notifier.act(NoticeCommand(action, old.id, old.version)), isFalse);
      }
      expect(await live(), before);
      expect((await inbox.view()).pairs, hasLength(1));
    });

    test('Delete takes it out of the inbox, and saves nothing', () async {
      final before = await live();
      expect(await notifier.act(tap(NoticeAction.delete)), isTrue);
      expect(await inbox.pending(), isEmpty);
      expect(await live(), before);
    });

    test('Delete works on a payment to review too (owner, 6 Dec 2026)', () async {
      await notifier.act(tap(NoticeAction.delete));
      await receive(() => [tea(260, shop: 'LAKE FOODS')]);
      expect(only().tone, NoticeTone.review, reason: 'a new shop needs a category');
      final before = await live();
      expect(await notifier.act(tap(NoticeAction.delete)), isTrue);
      expect(await inbox.pending(), isEmpty);
      expect(await live(), before);
      expect(api.showing, isEmpty);
    });

    test('Delete on a Self transfer? takes both messages', () async {
      await notifier.act(tap(NoticeAction.delete));
      await receive(() => [moneyOut(1), moneyIn(2)]);
      expect((only().tone, only().status), (NoticeTone.review, 'A self transfer, or a payment?'));
      final before = await live();
      expect(await notifier.act(tap(NoticeAction.delete)), isTrue);
      expect(await inbox.pending(), isEmpty);
      expect((await inbox.view()).pairs, isEmpty);
      expect(await live(), before);
    });

    test('Dismiss never works on a payment', () async {
      expect(await notifier.act(tap(NoticeAction.dismiss)), isFalse);
      expect(await inbox.pending(), hasLength(1));
      expect(api.showing, hasLength(1));
    });

    group('Yes, self transfer (owner, 3 Dec 2026)', () {
      Future<void> sentToMe() async {
        await notifier.act(tap(NoticeAction.delete));
        await ProfileNameStore(db).save('Asha');
        await receive(
          () => [
            sms(
              'AD-HDFCBK-S',
              'Sent Rs.150.00 from A/c *8124 on 14-11-26 to ASHA KUMAR.RRN 633400000009.Avl Bal Rs.1.',
            ),
          ],
        );
      }

      test('answers Is this you? as the app does, and saves nothing', () async {
        await sentToMe();
        final before = await live();
        final command = tap(NoticeAction.selfTransfer);
        expect(await notifier.act(command), isTrue);
        expect(await inbox.pending(), isEmpty);
        expect((await inbox.view()).pairs, isEmpty);
        expect(await live(), before);
        expect(api.showing, isEmpty);
        // The job may run twice.
        expect(await notifier.act(command), isFalse);
      });

      test('works on nothing else', () async {
        // A payment.
        expect(await notifier.act(tap(NoticeAction.selfTransfer)), isFalse);
        expect(await inbox.pending(), hasLength(1));
        await notifier.act(tap(NoticeAction.delete));
        // Only the amount matches.
        await receive(() => [moneyOut(1), moneyIn(2)]);
        expect(await notifier.act(tap(NoticeAction.selfTransfer)), isFalse);
        expect((await inbox.view()).pairs, hasLength(1));
      });

      test('an old one does nothing once the question changed', () async {
        await sentToMe();
        final old = only();
        // The owner changed their name, so it no longer looks like them.
        await ProfileNameStore(db).save('Ravi');
        await inbox.rematch();
        await notifier.refresh();
        expect(await notifier.act(NoticeCommand(NoticeAction.selfTransfer, old.id, old.version)), isFalse);
        expect(await inbox.pending(), hasLength(1));
      });
    });

    test('a removed card shows it again as unclear, and saves nothing', () async {
      final before = await live();
      final command = tap(NoticeAction.looksGood);
      await ledger.removeAccount(kiwi);
      await inbox.rematch();
      expect(await notifier.act(command), isFalse);
      expect(await live(), before);
      expect(only().tone, NoticeTone.review);
    });

    test('the job does what the tap says', () async {
      final before = await live();
      final on = only();
      final result = await NoticeActionJob(notifier)
          .run(JobRun(runId: 'r', attempt: 0, payload: 'looksGood:${on.id}:${on.version}'));
      expect(result.outcome, JobOutcome.done);
      expect(result.detail, 'action=looksGood changed=true');
      expect(await live(), before + 1);
    });
  });

  test('a job with a payload it cannot read changes nothing', () async {
    for (final payload in [null, '', 'looksGood', 'looksGood:a', 'save:a:b', 'looksGood::b', 'looksGood:a:b:c']) {
      final result = await NoticeActionJob(notifier).run(JobRun(runId: 'r', attempt: 0, payload: payload));
      expect(result.outcome, JobOutcome.failed, reason: '$payload');
    }
  });

  test('the version holds none of the words', () async {
    await receive(() => [tea(240)]);
    expect(only().version, matches(RegExp(r'^[0-9a-f]{16}$')));
  });
}
