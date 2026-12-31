import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/own_name.dart';
import 'package:loopd/core/capture_inbox/payment_notices.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';

/// The capture inbox rules (ADR 0007, proposal section 5). All messages are
/// made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String primary;
  late String kiwi;
  final received = DateTime(2026, 11, 15, 11);

  IncomingSms sms(String address, String body) => IncomingSms(address: address, body: body, receivedAt: received);
  final kiwiSpend = sms(
    'AX-YESBNK-S',
    'INR 705.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 14-11-2026 10:39:21 am. Avl Lmt INR 1,000.00',
  );
  final primarySpend = sms(
    'VM-FEDBNK-S',
    'Rs 62.00 debited from your A/c XX2210 to VPA malabarcorn@okaxis on 13-11-2026 10:29. UPI Ref No 456712398765',
  );

  Future<List<InboxItem>> pending() => inbox.pending();
  Future<int> live() async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM ledger_transactions WHERE deleted_at IS NULL').getSingle())
          .read<int>('n');

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => received);
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
    inbox = CaptureInboxEngine(db, ledger, clock: () => received);
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  test('a detected payment waits in the inbox and is not money yet', () async {
    final report = await inbox.ingest([kiwiSpend]);
    expect(report.added, 1);
    final items = await pending();
    expect(items, hasLength(1));
    final item = items.single;
    expect(item.state, InboxState.ready);
    expect(item.accountId, kiwi);
    expect(item.method, PaymentMethod.creditCard);
    expect(item.channel, 'upi_qr');
    expect(item.amountPaise, 70500);
    expect(await live(), 0, reason: 'nothing detected is saved silently');
  });

  test('the same message read twice is kept once', () async {
    await inbox.ingest([kiwiSpend]);
    final again = await inbox.ingest([kiwiSpend]);
    expect(again.added, 0);
    expect(again.skipped, 1);
    expect(await pending(), hasLength(1));
  });

  test('Looks Good saves the expense under the id it was given, once', () async {
    await inbox.ingest([kiwiSpend]);
    final item = (await pending()).single;
    final id = await inbox.confirm(item.id);
    expect(id, item.transactionId);
    final expense = await ledger.getExpense(id);
    expect(expense!.amountPaise, 70500);
    expect(expense.fundingAccountId, kiwi);
    expect(expense.method, PaymentMethod.creditCard);
    expect(expense.channel, 'upi_qr');
    expect(expense.categoryId, miscCategoryId);
    expect(expense.merchant, 'STATE TRANSPORT CO');
    expect(await pending(), isEmpty);
    await expectLater(
      inbox.confirm(item.id),
      throwsA(isA<InboxException>().having((e) => e.failure, 'failure', InboxFailure.alreadyHandled)),
    );
    expect(await live(), 1);
  });

  test('the message text is removed once confirmed', () async {
    await inbox.ingest([kiwiSpend]);
    final item = (await pending()).single;
    await inbox.confirm(item.id);
    final row = await db.customSelect('SELECT body FROM capture_drafts').getSingle();
    expect(row.read<String?>('body'), isNull);
  });

  test('a corrected item is saved with the corrections', () async {
    await inbox.ingest([kiwiSpend]);
    final item = (await pending()).single;
    final id = await inbox.confirm(
      item.id,
      expense: InboxExpense(
        amountPaise: 70500,
        method: PaymentMethod.creditCard,
        fundingAccountId: kiwi,
        categoryId: 'category-travel',
        occurredAt: item.occurredAt,
        merchant: 'State Transport',
      ),
    );
    expect((await ledger.getExpense(id))!.categoryId, 'category-travel');
  });

  test('the shop remembers its category for the next payment', () async {
    await inbox.ingest([kiwiSpend]);
    final first = (await pending()).single;
    await inbox.confirm(
      first.id,
      expense: InboxExpense(
        amountPaise: first.amountPaise,
        method: PaymentMethod.creditCard,
        fundingAccountId: kiwi,
        categoryId: 'category-travel',
        occurredAt: first.occurredAt,
        merchant: first.payee,
      ),
    );
    await inbox.ingest([
      sms('AX-YESBNK-S', 'INR 300.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 15-11-2026 09:00:00 am.'),
    ]);
    expect((await pending()).single.categoryId, 'category-travel');
    // The capture line (Phase 10) finds it by the same name.
    expect(await inbox.shopCategories(), {'state transport co': 'category-travel'});
  });

  group('what a shop remembers (30 Nov 2026)', () {
    IncomingSms again(int rupees) => sms(
      'AX-YESBNK-S',
      'INR $rupees.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 15-11-2026 09:00:00 am.',
    );
    Future<String> save({required String category, String? merchant}) async {
      final item = (await pending()).single;
      return inbox.confirm(
        item.id,
        expense: InboxExpense(
          amountPaise: item.amountPaise,
          method: PaymentMethod.creditCard,
          fundingAccountId: kiwi,
          categoryId: category,
          occurredAt: item.occurredAt,
          merchant: merchant ?? item.payee,
        ),
      );
    }

    test('Looks Good with no category saves Misc, but does not remember it', () async {
      await inbox.ingest([kiwiSpend]);
      final id = await inbox.confirm((await pending()).single.id);
      expect((await ledger.getExpense(id))!.categoryId, miscCategoryId);
      await inbox.ingest([again(300)]);
      expect((await pending()).single.categoryId, isNull);
    });

    test('Misc the owner picks is remembered', () async {
      await inbox.ingest([kiwiSpend]);
      await save(category: miscCategoryId);
      await inbox.ingest([again(300)]);
      expect((await pending()).single.categoryId, miscCategoryId);
    });

    test('a renamed shop is still known by the name in its SMS', () async {
      await inbox.ingest([kiwiSpend]);
      await save(category: 'category-travel', merchant: 'The bus');
      await inbox.ingest([again(300)]);
      expect((await pending()).single.categoryId, 'category-travel');
    });

    test('a category changed later in Money is remembered', () async {
      await inbox.ingest([kiwiSpend]);
      final id = await save(category: 'category-travel', merchant: 'The bus');
      await inbox.learnCategory(id, 'category-food');
      await inbox.ingest([again(300)]);
      expect((await pending()).single.categoryId, 'category-food');
    });

    test('an expense typed in by hand teaches nothing', () async {
      await inbox.learnCategory('no-such-transaction', 'category-food');
      await inbox.ingest([kiwiSpend]);
      expect((await pending()).single.categoryId, isNull);
    });
  });

  test('Undo after Looks Good removes the expense and the item waits again', () async {
    await inbox.ingest([kiwiSpend]);
    final item = (await pending()).single;
    await inbox.confirm(item.id);
    await inbox.undoConfirm(item.id);
    expect(await live(), 0);
    final back = (await pending()).single;
    expect(back.id, item.id);
    expect(back.transactionId, isNot(item.transactionId));
    await inbox.confirm(back.id);
    expect(await live(), 1);
  });

  test('a payment typed in by hand gets the message as evidence, not a second item', () async {
    final typed = await ledger.recordExpense(
      amountPaise: 6200,
      method: PaymentMethod.upi,
      fundingAccountId: primary,
      categoryId: 'category-snacks',
      occurredAt: DateTime(2026, 11, 13, 10),
    );
    final report = await inbox.ingest([primarySpend]);
    expect(report.matched, 1);
    expect(await pending(), isEmpty);
    final source = await db.customSelect('SELECT transaction_id, role FROM transaction_sources').getSingle();
    expect(source.read<String>('transaction_id'), typed);
    expect(source.read<String>('role'), 'evidence');
    expect(await live(), 1);
  });

  test('unknown digits, an unknown method and a person each need a look', () async {
    await inbox.ingest([
      sms('AX-YESBNK-S', 'INR 1,499.00 spent on YES BANK Card X9021 @UPI_SHOP 11-11-2026 10:00:00 am.'),
      sms('AX-ICICIT-S', 'Rs 899.00 paid to PAYU MERCHANT on 12-11-26. Ref 112233445566'),
      sms('AD-FEDBNK-S', 'Rs 2,000.00 sent to Arun Kumar via UPI from A/c XX2210 on 14-11-2026. Ref 556677889900'),
    ]);
    final items = await pending();
    expect(items.map((i) => i.state), everyElement(InboxState.needsLook));
    final reasons = {for (final i in items) i.payee: i.reasons.first};
    expect(reasons['SHOP'], LookReason.unknownAccount);
    expect(reasons['PAYU MERCHANT'], LookReason.unknownMethod);
    expect(reasons['Arun Kumar'], LookReason.toPerson);
    for (final i in items) {
      await expectLater(
        inbox.confirm(i.id),
        throwsA(isA<InboxException>().having((e) => e.failure, 'failure', InboxFailure.incomplete)),
      );
    }
  });

  test('ATM, salary and card bill messages are not spending: dismiss with Undo', () async {
    await inbox.ingest([
      sms('AD-HDFCBK-S', 'Rs.2000 withdrawn at ATM S1AN0000 from A/c XX8124 on 12-Nov-26 18:05.'),
      sms('VM-ICICIT-S', 'Acct XX5520 is credited with Rs 52,000.00 on 01-Nov-26 from ACME TECH.'),
      sms('AD-FEDBNK-S', 'Rs 8,450.00 debited from your A/c XX2210 via UPI to Kiwi Credit on 10-11-2026.'),
    ]);
    final items = await pending();
    expect(items.map((i) => i.state), everyElement(InboxState.notSpending));
    expect(items.map((i) => i.kind).toSet(), {InboxKind.atm, InboxKind.moneyIn, InboxKind.cardPayment});
    await expectLater(
      inbox.confirm(items.first.id),
      throwsA(isA<InboxException>().having((e) => e.failure, 'failure', InboxFailure.notSpending)),
    );
    await inbox.dismiss(items.first.id);
    expect(await pending(), hasLength(2));
    await inbox.restore(items.first.id);
    expect(await pending(), hasLength(3));
    expect(await live(), 0);
  });

  test('a ledger id can never be recorded twice', () async {
    await ledger.recordExpense(
      id: 'abc',
      amountPaise: 100,
      method: PaymentMethod.upi,
      fundingAccountId: primary,
      categoryId: 'category-food',
      occurredAt: received,
    );
    await expectLater(
      ledger.recordExpense(
        id: 'abc',
        amountPaise: 100,
        method: PaymentMethod.upi,
        fundingAccountId: primary,
        categoryId: 'category-food',
        occurredAt: received,
      ),
      throwsA(isA<LedgerException>().having((e) => e.failure, 'failure', LedgerFailure.alreadyRecorded)),
    );
  });

  test('an import batch lists what is still waiting', () async {
    await inbox.ingest([kiwiSpend, primarySpend], batch: 'b1');
    final batch = await inbox.viewOfBatch('b1');
    expect(batch.count, 2);
    await inbox.confirm(batch.items.first.id);
    expect((await inbox.viewOfBatch('b1')).count, 1);
  });

  test('Looks Good all saves every ready one at once, and one Undo brings them all back', () async {
    await inbox.ingest([kiwiSpend, primarySpend]);
    final ids = [for (final i in await inbox.pending()) i.id];
    await inbox.confirmAll(ids);
    expect(await inbox.pending(), isEmpty);
    expect(await live(), 2);
    await inbox.undoConfirmAll(ids);
    expect(await inbox.pending(), hasLength(2));
    expect(await live(), 0);
  });

  test('Looks Good all saves none if one cannot be saved', () async {
    await inbox.ingest([
      kiwiSpend,
      sms('AX-ICICIT-S', 'Rs 899.00 paid to PAYU MERCHANT on 12-11-26. Ref 112233445566'),
    ]);
    final ids = [for (final i in await inbox.pending()) i.id];
    await expectLater(inbox.confirmAll(ids), throwsA(isA<InboxException>()));
    expect(await inbox.pending(), hasLength(2));
    expect(await live(), 0);
  });

  test('one shop picked into a category: all saved in it, and the shop remembers it', () async {
    await inbox.ingest([
      kiwiSpend,
      sms('AX-YESBNK-S', 'INR 300.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 12-11-2026 09:00:00 am.'),
    ]);
    final ids = [for (final i in await inbox.pending()) i.id];
    final saved = await inbox.confirmAll(ids, categoryId: 'category-travel');
    for (final id in saved) {
      final item = await inbox.getItem(id);
      expect((await ledger.getExpense(item!.transactionId))!.categoryId, 'category-travel');
    }
    await inbox.ingest([
      sms('AX-YESBNK-S', 'INR 90.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 15-11-2026 08:00:00 am.'),
    ]);
    expect((await inbox.pending()).single.categoryId, 'category-travel');
  });

  test('a card added later is matched to the payments already waiting', () async {
    await inbox.ingest([
      sms('AX-YESBNK-S', 'INR 1,499.00 spent on YES BANK Card X9021 @UPI_SHOE SHOP 11-11-2026 10:00:00 am.'),
      sms('AX-ICICIT-S', 'Rs 899.00 paid from ICICI Bank Card XX7781 to PAYU on 12-11-26.'),
    ]);
    expect((await inbox.pending()).map((i) => i.state), everyElement(InboxState.needsLook));
    final second = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Gold',
      bankCode: 'YESBNK',
      last4: '9021',
    );
    expect(await inbox.rematch(), 1);
    final shoe = (await inbox.pending()).firstWhere((i) => i.payee == 'SHOE SHOP');
    expect(shoe.accountId, second);
    expect(shoe.state, InboxState.ready);
    // Removing it again: the payment waits for a card once more.
    await ledger.removeAccount(second);
    await inbox.rematch();
    expect((await inbox.pending()).firstWhere((i) => i.payee == 'SHOE SHOP').state, InboxState.needsLook);
  });

  test('a shop categorised later passes its category to the payments still waiting', () async {
    await inbox.ingest([kiwiSpend]);
    final first = (await inbox.pending()).single;
    await inbox.confirmAll([first.id], categoryId: 'category-travel');
    await inbox.undoConfirm(first.id);
    // A waiting payment of the same shop with no category yet.
    await inbox.ingest([
      sms('AX-YESBNK-S', 'INR 60.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 15-11-2026 07:00:00 am.'),
    ]);
    await inbox.rematch();
    expect((await inbox.pending()).every((i) => i.categoryId == 'category-travel'), isTrue);
  });

  group('pairs', () {
    // No shared reference, so they are asked about: the same one is sure, and
    // closes by itself.
    final transferOut = sms(
      'VM-FEDBNK-S',
      'Rs 5,000.00 debited from your A/c XX2210 on 14-11-2026. UPI Ref No 612345678901',
    );
    final transferIn = sms(
      'AD-HDFCBK-S',
      'Rs 5,000.00 credited to your A/c XX8124 on 14-11-2026. UPI Ref No 612345678977',
    );
    Matcher failsWith(InboxFailure failure) =>
        throwsA(isA<InboxException>().having((e) => e.failure, 'failure', failure));

    setUp(() => ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '8124'));

    test('a transfer between own accounts can never be saved with one tap', () async {
      await inbox.ingest([transferOut, transferIn, kiwiSpend]);
      final view = await inbox.view();
      expect(view.pairs.single.isSure, isFalse);
      expect(view.items.single.payee, 'STATE TRANSPORT CO');
      final out = view.pairs.single.out.id;
      await expectLater(inbox.confirm(out), failsWith(InboxFailure.incomplete));
      // Even from a screen that still shows it as a single payment.
      await expectLater(inbox.confirmAll([view.items.single.id, out]), failsWith(InboxFailure.incomplete));
      await expectLater(inbox.confirmAll([out], categoryId: 'category-food'), failsWith(InboxFailure.incomplete));
      expect(await live(), 0);
    });

    // ICICI writes InfoBIL*NEFT. The two messages share no reference, so the
    // amount, the days and both accounts match them, and the owner is asked.
    test('a NEFT transfer told by both banks is asked about as a self transfer', () async {
      await ledger.addAccount(kind: AccountKind.bank, name: 'Salary', bankCode: 'ICICIT', last4: '864');
      final debit = sms(
        'AD-ICICIT-S',
        'ICICI Bank Acc XX864 debited Rs. 7,350.00 on 14-Nov-26 InfoBIL*NEFT*IN12.Avl Bal Rs. 8,615.40.',
      );
      final credit = sms(
        'AD-HDFCBK-S',
        'Update! INR 7,350.00 deposited in HDFC Bank A/c XX8124 on 14-NOV-26 for '
            'NEFT Cr-ABCD0EF0001-ASHA KUMAR-Asha Kumar-INXXXXXXXXXX0000.Avl bal INR 9,615.40.',
      );
      for (final order in [
        [debit, credit],
        [credit, debit],
      ]) {
        await inbox.ingest(order);
        final pair = (await inbox.view()).pairs.single;
        expect((pair.kind, pair.isSure), (PairKind.transfer, false));
        expect((pair.out.last4, pair.into?.last4), ('864', '8124'));
        expect((await inbox.view()).items, isEmpty);
        // Yes: nothing is saved, and neither message waits any more.
        await inbox.dismissPair(pair);
        expect((await inbox.view()).isEmpty, isTrue);
        expect(await live(), 0);
        await db.delete(db.captureDrafts).go();
      }
    });

    test('a payment that could be one of two transfers is not a one-tap save either', () async {
      await inbox.ingest([
        sms('VM-FEDBNK-S', 'Rs 500.00 debited from your A/c XX2210 to VPA grocer@okaxis on 13-11-2026.'),
        sms('AD-HDFCBK-S', 'Rs 500.00 credited to A/c XX8124 on 14-11-26 from VPA friend@okaxis'),
        sms('AD-HDFCBK-S', 'Rs 500.00 credited to A/c XX8124 on 14-11-26 from VPA cousin@okaxis'),
      ]);
      final view = await inbox.view();
      expect(view.pairs, isEmpty);
      final payment = view.items.firstWhere((i) => i.kind == InboxKind.spend);
      await expectLater(inbox.confirmAll([payment.id]), failsWith(InboxFailure.incomplete));
      // Checked by the owner in Review, it is saved.
      await inbox.confirm(
        payment.id,
        expense: InboxExpense(
          amountPaise: payment.amountPaise,
          method: PaymentMethod.upi,
          fundingAccountId: primary,
          categoryId: 'category-groceries',
          occurredAt: payment.occurredAt,
        ),
      );
      expect(await live(), 1);
    });

    test('both halves are kept when one bank sends both with one reference', () async {
      await ledger.addAccount(kind: AccountKind.creditCard, name: 'Swiggy', bankCode: 'HDFCBK', last4: '2290');
      await ledger.addAccount(kind: AccountKind.bank, name: 'Joint', bankCode: 'HDFCBK', last4: '3344');
      final report = await inbox.ingest([
        sms('AD-HDFCBK-S', 'Rs 900.00 debited from A/c XX8124 towards credit card bill on 10-11-26. Ref 700000000001'),
        sms('AD-HDFCBK-S', 'Payment of Rs 900.00 received on your Credit Card XX2290 on 10-11-26. Ref 700000000001'),
        sms('AD-HDFCBK-S', 'Rs 700.00 debited from A/c XX8124 on 11-11-26. Ref 700000000002'),
        sms('AD-HDFCBK-S', 'Rs 700.00 credited to A/c XX3344 on 11-11-26. Ref 700000000002'),
      ]);
      expect(report.added, 4);
      final view = await inbox.view();
      expect(view.items, isEmpty);
      expect(view.pairs.single.kind, PairKind.cardBill);
      expect(view.ownTransfers.single.amountPaise, 70000);
      // The same payment told twice is still kept once.
      final again = await inbox.ingest([
        sms('AD-HDFCBK-S', 'Alert: Rs 700.00 debited from A/c XX8124 on 11-11-26. Ref 700000000002'),
      ]);
      expect(again.added, 0);
    });

    test('Dismiss both, and its Undo, take both halves', () async {
      await inbox.ingest([transferOut, transferIn]);
      final pair = (await inbox.view()).pairs.single;
      final dismissed = await inbox.dismissPair(pair);
      expect(await inbox.pending(), isEmpty);
      await inbox.restorePair(pair, dismissed);
      expect((await inbox.view()).pairs, hasLength(1));
      expect(await live(), 0);
    });

    test('Dismiss both changes nothing when one half was already dealt with', () async {
      await inbox.ingest([transferOut, transferIn]);
      final pair = (await inbox.view()).pairs.single;
      await inbox.deleteItem(pair.into!.id);
      await expectLater(inbox.dismissPair(pair), failsWith(InboxFailure.alreadyHandled));
      expect((await inbox.pending()).single.id, pair.out.id);
    });

    test('It is a payment lasts, even after accounts change, until its Undo', () async {
      await inbox.ingest([transferOut, transferIn]);
      final pair = (await inbox.view()).pairs.single;
      await inbox.keepAsPayment(pair);
      await inbox.rematch();
      final view = await inbox.view();
      expect(view.pairs, isEmpty);
      expect(view.items, hasLength(2));
      await inbox.undoKeepAsPayment(pair);
      expect((await inbox.view()).pairs, hasLength(1));
    });

    test('the view updates when a pair is taken apart', () async {
      await inbox.ingest([transferOut, transferIn]);
      final counts = <int>[];
      final sub = inbox.watchView().listen((view) => counts.add(view.pairs.length));
      await pumpEventQueue();
      await inbox.keepAsPayment((await inbox.view()).pairs.single);
      await pumpEventQueue();
      await sub.cancel();
      expect(counts.first, 1);
      expect(counts.last, 0);
    });

    test('an import counts a pair as one', () async {
      await inbox.ingest([transferOut, transferIn, kiwiSpend], batch: 'b1');
      final found = await inbox.viewOfBatch('b1');
      expect(found.count, 2);
      expect(found.pairs, hasLength(1));
    });

    test('a card added later can complete a pair', () async {
      await inbox.ingest([
        sms('AD-FEDBNK-S', 'Rs 8,450.00 debited from your A/c XX2210 via UPI to Gold Credit on 10-11-2026.'),
        sms(
          'AX-YESBNK-S',
          'Payment of INR 8,450.00 has been received on your YES BANK Credit Card X9021 on 10-11-2026.',
        ),
      ]);
      // Until then the bank's message asks which card.
      expect((await inbox.view()).pairs.single.evidence, PairEvidence.bankSays);
      await ledger.addAccount(kind: AccountKind.creditCard, name: 'Gold', bankCode: 'YESBNK', last4: '9021');
      await inbox.rematch();
      final pair = (await inbox.view()).pairs.single;
      expect((pair.kind, pair.evidence), (PairKind.cardBill, PairEvidence.bothSides));
    });
  });

  group('not a payment', () {
    IncomingSms points(int n, String date) =>
        sms('AD-HDFCBK-S', 'Rs.$n paid in reward points credited to your HDFC Bank card XX2290 on $date');

    test('ignores every message like it, now and later, and keeps none of its words', () async {
      await inbox.ingest([points(120, '03-Nov-26'), points(95, '04-Nov-26'), kiwiSpend]);
      final one = (await inbox.pending()).firstWhere((i) => i.amountPaise == 12000);
      final preview = await inbox.previewIgnore(one.id);
      expect(preview!.others, 1);
      expect(preview.parts.where((p) => p.varies).map((p) => p.text), contains('120'));

      final ignored = await inbox.ignoreLike(one.id);
      expect(ignored.itemIds, hasLength(2));
      expect((await inbox.pending()).single.payee, 'STATE TRANSPORT CO');
      expect((await inbox.ingest([points(7, '09-Nov-26')])).added, 0);

      final kept = await db.customSelect('SELECT pattern FROM ignored_patterns').getSingle();
      expect(kept.read<String>('pattern'), matches(RegExp(r'^[0-9a-f]{16}$')));
      final bodies = await db
          .customSelect(
            'SELECT COUNT(*) AS n FROM capture_drafts WHERE body LIKE ?',
            variables: [Variable.withString('%reward%')],
          )
          .getSingle();
      expect(bodies.read<int>('n'), 0);
    });

    test('Undo brings them back, and such messages are read again', () async {
      await inbox.ingest([points(120, '03-Nov-26'), points(95, '04-Nov-26')]);
      final ignored = await inbox.ignoreLike((await inbox.pending()).first.id);
      await inbox.undoIgnore(ignored);
      expect(await inbox.pending(), hasLength(2));
      expect((await inbox.ingest([points(7, '09-Nov-26')])).added, 1);
    });

    test('ignoring one Paytm QR message never hides another shop', () async {
      IncomingSms qr(String id, int n) =>
          sms('VM-FEDBNK-S', 'Rs $n.00 debited from your A/c XX2210 to VPA paytmqr$id@paytm on 13-11-2026.');
      await inbox.ingest([qr('28100', 40)]);
      await inbox.ignoreLike((await inbox.pending()).single.id);
      expect((await inbox.ingest([qr('99999', 60)])).added, 1);
      expect((await inbox.ingest([qr('28100', 75)])).added, 0);
    });

    test('a message whose text is gone cannot be used', () async {
      await inbox.ingest([points(120, '03-Nov-26')]);
      final id = (await inbox.pending()).single.id;
      await inbox.dismiss(id);
      await inbox.restore(id);
      expect(await inbox.previewIgnore(id), isNull);
      await expectLater(inbox.ignoreLike(id), throwsA(isA<InboxException>()));
    });
  });

  group('what Today hears (30 Nov 2026 bug)', () {
    // Today watches the ledger and the inbox together. Drift shares a stream
    // between equal SQL, so each must hear its own changes, whichever
    // started first.
    for (final ledgerFirst in [true, false]) {
      test('a dismiss and a new expense both show, ledger first: $ledgerFirst', () async {
        await inbox.ingest([kiwiSpend, primarySpend]);
        final counts = <int>[];
        final totals = <int>[];
        final watchers = [
          () => ledger
              .watchSpending(DateTime(2026, 11), DateTime(2026, 12))
              .listen((report) => totals.add(report.entries.length)),
          () => inbox.watchView().listen((view) => counts.add(view.count)),
        ];
        final subs = [for (final start in ledgerFirst ? watchers : watchers.reversed) start()];
        await pumpEventQueue();
        await inbox.dismiss((await inbox.pending()).first.id);
        await pumpEventQueue();
        expect(counts.last, 1);
        await ledger.recordExpense(
          amountPaise: 100,
          method: PaymentMethod.upi,
          fundingAccountId: primary,
          categoryId: 'category-food',
          occurredAt: DateTime(2026, 11, 2),
        );
        await pumpEventQueue();
        expect(totals.last, 1);
        for (final sub in subs) {
          await sub.cancel();
        }
      });
    }
  });

  group('a card bill paid through an app such as Kiwi (30 Nov 2026)', () {
    final fromBank = sms(
      'AD-FEDBNK-S',
      'Rs 8,450.00 debited from your A/c XX2210 via UPI to Kiwi Credit on 10-11-2026. Ref 778899001122',
    );
    final fromCard = sms(
      'AX-YESBNK-S',
      'Payment of INR 8,450.00 has been received on your YES BANK Credit Card X4417 on 10-11-2026. Thank you.',
    );
    IncomingSms app({String from = 'AX-KIWIAP-S', DateTime? at}) => IncomingSms(
      address: from,
      body: 'Your YES Bank Credit Card XXXX-4417 bill of Rs. 8450.0 has been successfully paid via Kiwi.',
      receivedAt: at ?? received,
    );
    Future<String> only() async => (await inbox.view()).items.single.id;

    test('is never spending, and is matched to the card whoever sends it', () async {
      for (final from in ['AX-KIWIAP-S', 'AX-YESBNK-S']) {
        await inbox.ingest([app(from: from)]);
        final item = (await inbox.view()).items.single;
        expect((item.kind, item.state), (InboxKind.cardPayment, InboxState.notSpending), reason: from);
        expect((item.accountId, item.senderCode), (kiwi, 'YESBNK'), reason: from);
        await expectLater(inbox.confirm(item.id), throwsA(isA<InboxException>()));
        await inbox.deleteItem(item.id);
      }
      expect(await live(), 0);
    });

    test('all three messages are one sure card bill, in any order', () async {
      final all = [fromBank, fromCard, app()];
      for (final order in [
        [0, 1, 2],
        [0, 2, 1],
        [1, 0, 2],
        [1, 2, 0],
        [2, 0, 1],
        [2, 1, 0],
      ]) {
        await inbox.ingest([for (final i in order) all[i]]);
        final view = await inbox.view();
        expect(view.items, isEmpty, reason: '$order');
        expect(view.pairs.single.evidence, PairEvidence.bothSides, reason: '$order');
        await inbox.dismissPair(view.pairs.single);
        expect(await inbox.pending(), isEmpty, reason: '$order');
        await db.delete(db.captureDrafts).go();
      }
    });

    test('a bank debit that names no card bill is asked about, and is never a one-tap save', () async {
      final plain = sms('AD-FEDBNK-S', 'Rs 8,450.00 debited from your A/c XX2210 on 10-11-2026. Ref 778899001122');
      await inbox.ingest([plain, fromCard, app()]);
      final view = await inbox.view();
      expect(view.items, isEmpty);
      expect((view.pairs.single.kind, view.pairs.single.isSure), (PairKind.cardBill, false));
      await expectLater(inbox.confirmAll([view.pairs.single.out.id]), throwsA(isA<InboxException>()));
    });

    test('Undo after dismissing all three brings back one card bill', () async {
      await inbox.ingest([fromBank, fromCard, app()]);
      final pair = (await inbox.view()).pairs.single;
      final dismissed = await inbox.dismissPair(pair);
      await inbox.restorePair(pair, dismissed);
      expect(await inbox.pending(), hasLength(3));
      expect((await inbox.view()).count, 1);
    });

    test('the card and the app are one item; Dismiss, Delete and Undo take both', () async {
      await inbox.ingest([fromCard, app()]);
      for (final close in [inbox.dismiss, inbox.deleteItem]) {
        final id = await only();
        await close(id);
        expect(await inbox.pending(), isEmpty);
        final texts = await db.select(db.captureDrafts).get();
        expect(texts.map((row) => row.body), everyElement(isNull), reason: 'no text is kept');
        await inbox.restore(id);
        expect(await inbox.pending(), hasLength(2));
        expect((await inbox.view()).count, 1);
      }
    });

    test('one that comes after the bill was dismissed is not asked about again', () async {
      for (final (first, second) in [(fromCard, app()), (app(), fromCard)]) {
        await inbox.ingest([first]);
        final id = await only();
        await inbox.dismiss(id);
        expect((await inbox.ingest([second])).added, 0);
        expect(await inbox.pending(), isEmpty);
        // The bank's message still finds one other half, not two.
        await inbox.ingest([fromBank]);
        expect((await inbox.view()).pairs.single.into!.id, id);
        await db.delete(db.captureDrafts).go();
      }
    });

    test('one that comes after the bank and card were dismissed is not asked about either', () async {
      await inbox.ingest([fromBank, fromCard]);
      await inbox.dismissPair((await inbox.view()).pairs.single);
      await inbox.ingest([app()]);
      expect(await inbox.pending(), isEmpty);
    });

    test('corrected into an expense: saved once, without the app’s mark, and Undo brings back one', () async {
      await inbox.ingest([app(at: received.subtract(const Duration(hours: 1))), fromCard]);
      final item = (await inbox.view()).items.single;
      expect(item.isFromBillApp, isTrue);
      expect(item.channel, isNull);
      final saved = await inbox.confirm(
        item.id,
        expense: InboxExpense(
          amountPaise: item.amountPaise,
          method: PaymentMethod.creditCard,
          fundingAccountId: kiwi,
          categoryId: miscCategoryId,
          occurredAt: item.occurredAt,
          channel: item.channel,
        ),
      );
      expect((await ledger.getExpense(saved))!.channel, isNull);
      expect(await inbox.pending(), isEmpty);
      await inbox.undoConfirm(item.id);
      expect((await inbox.view()).count, 1);
      expect(await live(), 0);
    });

    test('a card saved later makes the two one', () async {
      await ledger.removeAccount(kiwi);
      await inbox.ingest([
        // No digits here, so nothing says it is the same card yet.
        sms('AX-YESBNK-S', 'Payment of INR 8,450.00 received on your YES BANK Credit Card on 10-11-2026.'),
        app(),
      ]);
      expect((await inbox.view()).items, hasLength(2));
      await ledger.addAccount(kind: AccountKind.creditCard, name: 'New', bankCode: 'YESBNK', last4: '4417');
      await inbox.rematch();
      expect((await inbox.view()).items, hasLength(1));
    });

    test('ignoring messages like it counts only what is shown', () async {
      await inbox.ingest([fromCard, app()]);
      final id = await only();
      expect((await inbox.previewIgnore(id))!.others, 0);
      final ignored = await inbox.ignoreLike(id);
      expect(await inbox.pending(), isEmpty);
      await inbox.undoIgnore(ignored);
      expect((await inbox.view()).count, 1);
    });

    test('ignored messages from the app stay ignored', () async {
      await inbox.ingest([app()]);
      await inbox.ignoreLike(await only());
      await inbox.ingest([
        sms('AX-KIWIAP-S', 'Your YES Bank Credit Card XXXX-4417 bill of Rs. 99.0 has been successfully paid via Kiwi.'),
      ]);
      expect(await inbox.pending(), isEmpty);
    });
  });

  group('an SMS with two or three digits (1 Dec 2026)', () {
    final salary = sms('VM-ICICIT-S', 'ICICI Bank Account XX864 credited:Rs. 520.00 on 01-Nov-26. Info INF*INFT*01.');
    final debit = sms(
      'AD-ICICIT-S',
      'ICICI Bank Acct XX864 debited for Rs 150.00 on 14-Nov-26; LAKE FOODS credited. UPI:633412345678.',
    );
    Future<String> icici(String digits, {AccountKind kind = AccountKind.bank}) =>
        ledger.addAccount(kind: kind, name: 'ICICI $digits', bankName: 'ICICI Bank', bankCode: 'ICICIT', last4: digits);
    String question(InboxItem item) => lookQuestion(item, item.reasons.first);

    test('matches the account that ends in them, saved with three digits or four', () async {
      for (final saved in ['864', '4864']) {
        final account = await icici(saved);
        // Another account at the bank, and its card, are not confused with it.
        final other = await icici('7742');
        final card = await icici('3864', kind: AccountKind.creditCard);
        await inbox.ingest([salary, debit]);
        final items = await pending();
        expect(items.map((item) => item.accountId), everyElement(account), reason: saved);
        expect(items.map((item) => item.last4), everyElement('864'), reason: 'never filled in');
        final spend = items.firstWhere((item) => item.kind == InboxKind.spend);
        expect(spend.state, InboxState.ready);
        final id = await inbox.confirm(spend.id);
        expect((await ledger.getExpense(id))!.fundingAccountId, account, reason: 'so Money counts it there');
        await db.customStatement('DELETE FROM transaction_sources');
        await db.customStatement('DELETE FROM capture_drafts');
        for (final id in [account, other, card]) {
          await ledger.removeAccount(id);
        }
      }
    });

    test('never picks the bank’s only account when its digits differ', () async {
      await icici('7742');
      await inbox.ingest([debit]);
      final item = (await pending()).single;
      expect((item.accountId, item.state), (null, InboxState.needsLook));
      expect(question(item), 'Account ••864 isn’t saved · add it?');
      await expectLater(inbox.confirm(item.id), throwsA(isA<InboxException>()));
    });

    test('asks which account when two fit, and stops asking when one is left', () async {
      final first = await icici('4864');
      final second = await icici('3864');
      await inbox.ingest([debit]);
      final item = (await pending()).single;
      expect((item.accountId, item.state), (null, InboxState.needsLook));
      expect(question(item), 'Which account was it?');
      expect(question((await inbox.getItem(item.id))!), 'Which account was it?');
      await ledger.removeAccount(second);
      await inbox.rematch();
      expect((await pending()).single.accountId, first);
    });

    test('four digits match a three-digit account, and only equal four digits', () async {
      final short = await icici('864');
      IncomingSms four(String digits) =>
          sms('AD-ICICIT-S', 'ICICI Bank Acct XX$digits debited for Rs 160.00 on 14-Nov-26; LAKE FOODS credited.');
      await inbox.ingest([four('4864'), four('3927')]);
      expect({for (final i in await pending()) i.last4: i.accountId}, {'4864': short, '3927': null});
      await ledger.saveAccountDetails(short, nickname: 'Salary', isDefault: false, last4: '3864');
      await inbox.rematch();
      expect((await pending()).map((i) => i.accountId), everyElement(isNull));
    });

    test('two digits only confirm the bank’s one card', () async {
      final bill = sms('AD-RBLBNK-S', 'Payment of INR 850.00 received on RBL Bank Credit Card XX12 on 13-11-2026.');
      Future<String> rbl(String digits) =>
          ledger.addAccount(kind: AccountKind.creditCard, name: 'RBL $digits', bankCode: 'RBLBNK', last4: digits);
      final wrong = await rbl('5534');
      await inbox.ingest([bill]);
      expect((await pending()).single.accountId, isNull);
      final right = await rbl('5512');
      await inbox.rematch();
      expect((await pending()).single.accountId, isNull, reason: 'two cards');
      await ledger.removeAccount(wrong);
      await inbox.rematch();
      expect((await pending()).single.accountId, right);
    });

    test('with two digits and two accounts, it asks which, and never says it isn’t saved', () async {
      await icici('4864');
      await icici('7742');
      await inbox.ingest([
        sms('AD-ICICIT-S', 'ICICI Bank Acct XX64 debited for Rs 150.00 on 14-Nov-26; LAKE FOODS credited.'),
      ]);
      expect(question((await pending()).single), 'Which account was it?');
    });

    test('waiting messages are read again; dealt with ones and Money are left alone', () async {
      final wrong = await icici('7742');
      final other = sms('AD-ICICIT-S', 'ICICI Bank Acct XX864 debited for Rs 99.00 on 13-Nov-26; LAKE BOOKS credited.');
      await inbox.ingest([debit, other]);
      // As they were kept before: no digits, and the bank's only account.
      await db.customStatement('UPDATE capture_drafts SET last4 = NULL, account_id = ?', [wrong]);
      final items = await pending();
      final saved = await inbox.confirm(items.firstWhere((i) => i.amountPaise == 9900).id);
      expect(await inbox.rematch(), 1);
      final item = (await pending()).single;
      expect((item.last4, item.accountId), ('864', null));
      expect((await ledger.getExpense(saved))!.fundingAccountId, wrong);
      final right = await icici('864');
      await inbox.rematch();
      expect((await pending()).single.accountId, right);
      expect(await inbox.rematch(), 0, reason: 'nothing more to change');
    });

    test('a pasted one is never matched, now or later', () async {
      await icici('864');
      const text = 'ICICI Bank Acct XX864 debited for Rs 150.00 on 14-Nov-26; LAKE FOODS credited.';
      final read = await inbox.readPasted(text);
      expect((read.item!.accountId, question(read.item!)), (null, 'Which account was it?'));
      await inbox.addPasted(text);
      await inbox.rematch();
      final item = (await pending()).single;
      expect((item.accountId, question(item)), (null, 'Which account was it?'));
    });

    test('a saved account changes the question even when the item stays the same', () async {
      await icici('7742');
      await inbox.ingest([
        sms('AD-ICICIT-S', 'ICICI Bank Acct XX64 debited for Rs 150.00 on 14-Nov-26; LAKE FOODS credited.'),
      ]);
      final questions = <String>[];
      final watching = inbox.watchView().listen((view) => questions.add(question(view.items.single)));
      await pumpEventQueue();
      await icici('4864');
      expect(await inbox.rematch(), 0);
      await pumpEventQueue();
      expect(questions.first, 'Account ••64 isn’t saved · add it?');
      expect(questions.last, 'Which account was it?');
      await watching.cancel();
    });
  });

  group('a pasted message', () {
    const spend =
        'INR 705.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 14-11-2026 10:39:21 am. Avl Lmt INR 1,23,456.00';
    const federal =
        'Rs 62.00 debited from your A/c XX2210 to VPA malabarcorn@okaxis on 13-11-2026 10:29. '
        'UPI Ref No 456712398765 - Federal Bank';
    Future<String> add(String text) async {
      final added = await inbox.addPasted(text);
      expect(added.outcome, PasteOutcome.added);
      return added.itemId!;
    }

    test('reading it saves nothing, and adding it is not money yet', () async {
      final read = await inbox.readPasted(spend);
      expect(read.status, PasteStatus.found);
      expect((read.item!.accountId, read.item!.state), (kiwi, InboxState.ready));
      expect((read.item!.isPasted, read.item!.senderCode), (true, 'YESBNK'));
      expect(await db.select(db.captureDrafts).get(), isEmpty);
      final id = await add(spend);
      expect((await pending()).single.id, id);
      expect((await pending()).single.isPasted, isTrue);
      expect(await live(), 0);
      await inbox.confirm(id);
      expect(await live(), 1);
      expect((await db.select(db.captureDrafts).get()).single.body, isNull);
    });

    test('one that is not a payment, is empty or is too long adds nothing', () async {
      for (final text in [
        '',
        '   ',
        'See you at 5',
        '482913 is your OTP for Rs 499.00.',
        '$spend ${'x' * CaptureInboxEngine.pasteMax}',
      ]) {
        expect((await inbox.readPasted(text)).status, PasteStatus.none);
        expect((await inbox.addPasted(text)).outcome, PasteOutcome.none);
      }
      expect(await db.select(db.captureDrafts).get(), isEmpty);
    });

    test('the same message is kept once, by SMS or pasted, in either order', () async {
      final viaSms = IncomingSms(address: 'AX-YESBNK-S', body: spend, receivedAt: received);
      // A sender Loopd does not list, known only from the SMS itself.
      final unlisted = IncomingSms(address: 'AX-NEWBNK-S', body: '$federal.', receivedAt: received);
      await inbox.ingest([viaSms, unlisted]);
      for (final text in [spend, '  ${spend.replaceAll(' ', '\n')} ', '$federal.']) {
        expect((await inbox.readPasted(text)).status, PasteStatus.already, reason: text);
        expect((await inbox.addPasted(text)).outcome, PasteOutcome.already, reason: text);
      }
      expect(await pending(), hasLength(2));
      await db.delete(db.captureDrafts).go();

      await add(spend);
      expect((await inbox.ingest([viaSms])).added, 0);
      expect((await inbox.addPasted(spend)).outcome, PasteOutcome.already);
      expect(await pending(), hasLength(1));
    });

    test('it stays known after it was dealt with', () async {
      await inbox.ingest([kiwiSpend]);
      await inbox.confirm((await pending()).single.id);
      expect((await inbox.readPasted(kiwiSpend.body)).status, PasteStatus.already);
    });

    test('a forwarded copy with other words is known by its reference, in either order', () async {
      final viaSms = IncomingSms(address: 'VM-FEDBNK-S', body: federal, receivedAt: received);
      const forwarded = 'Fwd: $federal';
      await inbox.ingest([viaSms]);
      expect((await inbox.readPasted(forwarded)).status, PasteStatus.already);
      await db.delete(db.captureDrafts).go();
      // Without the bank's name, so it has no sender at all.
      await add('Fwd: ${federal.replaceAll(' - Federal Bank', '')}');
      expect((await inbox.ingest([viaSms])).added, 0);
    });

    test('a message from a sender that is not listed is known by its text alone', () async {
      // No reference, so nothing else can tell.
      const text = 'Rs 45.00 debited from A/c XX7788 to LAKE STORES on 13-11-2026.';
      await inbox.ingest([sms('AX-NEWBNK-S', text)]);
      expect((await pending()).single.reference, isNull);
      expect((await inbox.readPasted(text)).status, PasteStatus.already);
    });

    test('a word read as a reference never hides another payment', () async {
      // The same sender, or none, and the same amount each time.
      for (final bank in ['', ' -Federal Bank']) {
        for (final shop in ['ONE', 'TWO']) {
          await add('Rs 99.00 debited from A/c XX2210 to SHOP $shop. Ref pending$bank');
        }
      }
      final items = await pending();
      expect(items, hasLength(4));
      expect(items.map((item) => item.reference), everyElement('pending'));
    });

    test('a Kiwi bill is known again, though its sender was not kept', () async {
      const bill = 'Your YES Bank Credit Card XXXX-4417 bill of Rs. 8450.0 has been successfully paid via Kiwi.';
      await inbox.ingest([sms('AX-KIWIAP-S', bill)]);
      await inbox.dismiss((await pending()).single.id);
      expect((await inbox.readPasted(bill)).status, PasteStatus.already);
      expect((await inbox.readPasted(bill.replaceAll('8450', '8460'))).status, PasteStatus.found);
    });

    test('an expense typed in by hand is matched, not added twice', () async {
      await ledger.recordExpense(
        amountPaise: 70500,
        method: PaymentMethod.creditCard,
        fundingAccountId: kiwi,
        categoryId: miscCategoryId,
        occurredAt: DateTime(2026, 11, 14, 12),
      );
      expect((await inbox.addPasted(spend)).outcome, PasteOutcome.matched);
      expect(await pending(), isEmpty);
      expect(await live(), 1);
    });

    test('the account is never guessed, now or after accounts change', () async {
      for (final text in [
        // No bank.
        'Rs 10.00 debited from A/c XX2210 to SHOP A on 13-11-2026.',
        // The bank, but no digits: it may be who was paid.
        'Rs 20.00 paid to Federal Bank via UPI on 13-11-2026.',
        // Two banks.
        'Rs 30.00 debited from Federal Bank A/c XX2210 to HDFC Bank on 13-11-2026.',
        // Not the bank that is listed.
        'Rs 40.00 debited from South Indian Bank A/c XX6630 on 13-11-2026.',
        'Rs 50.00 debited from A/c XX3306 to VPA asha@sbi on 13-11-2026.',
      ]) {
        final read = await inbox.readPasted(text);
        expect(read.item!.accountId, isNull, reason: text);
        expect(read.item!.state, InboxState.needsLook, reason: text);
        await add(text);
      }
      await ledger.addAccount(kind: AccountKind.bank, name: 'Indian', bankCode: 'INDBNK', last4: '6630');
      await ledger.addAccount(kind: AccountKind.bank, name: 'State', bankCode: 'SBIINB', last4: '3306');
      await inbox.rematch();
      expect((await pending()).map((item) => item.accountId), everyElement(isNull));
    });

    test('an account saved later is matched by its bank and digits', () async {
      await add('Rs 10.00 debited from HDFC Bank A/c XX8124 to SHOP A on 13-11-2026.');
      final hdfc = await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '8124');
      await inbox.rematch();
      expect((await pending()).single.accountId, hdfc);
    });

    test('an old message pairs by its own date, not by when it was pasted', () async {
      await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '8124');
      IncomingSms out(int day) => IncomingSms(
        address: 'VM-FEDBNK-S',
        body: 'Rs 5,000.00 debited from your A/c XX2210 on 0$day-11-2026.',
        receivedAt: DateTime(2026, 11, day, 12),
      );
      const credit = 'Rs 5,000.00 credited to HDFC Bank A/c XX8124 on 02-11-2026.';
      await inbox.ingest([out(2)]);
      await add(credit);
      expect((await inbox.view()).pairs, hasLength(1));
      await db.delete(db.captureDrafts).go();
      await inbox.ingest([out(9)]);
      await add(credit);
      expect((await inbox.view()).pairs, isEmpty);
    });

    test('pasting is asked for, so ignored messages can still be added', () async {
      await inbox.ingest([kiwiSpend]);
      await inbox.ignoreLike((await pending()).single.id);
      final other = kiwiSpend.body.replaceAll('705.00', '706.00');
      expect((await inbox.readPasted(other)).status, PasteStatus.found);
    });

    test('with no bank there is no pattern to ignore', () async {
      final id = await add('Rs 10.00 debited from A/c XX2210 to SHOP A on 13-11-2026.');
      expect(await inbox.previewIgnore(id), isNull);
    });

    test('it is never announced', () async {
      await add(spend);
      expect((await inbox.detectedAfter(0)).ids, isEmpty);
    });
  });

  group('money in dismissed first (30 Nov 2026 bug)', () {
    final debit = sms('AD-INDBNK-S', 'A/c *6630 debited Rs. 150.00 on 14-11-26 to ASHA K. UPI:633400000001.');
    final credit = sms('AD-FEDBNK-S', 'Rs 150.00 credited to your A/c XX2210 on 14-11-2026. Ref No 633400000077');
    final later = sms('AD-INDBNK-S', 'A/c *6630 debited Rs. 150.00 on 15-11-26 to GROCER. UPI:700000000001.');

    Future<String> dismissMoneyIn() async {
      final id = (await inbox.pending()).firstWhere((i) => i.kind == InboxKind.moneyIn).id;
      await inbox.dismiss(id);
      return id;
    }

    Future<void> addIndian() async {
      await ledger.addAccount(kind: AccountKind.bank, name: 'Indian', bankCode: 'INDBNK', last4: '6630');
      await inbox.rematch();
    }

    test('the money out is still a self transfer once its bank is added', () async {
      await inbox.ingest([debit, credit]);
      await dismissMoneyIn();
      await addIndian();
      final view = await inbox.view();
      expect(view.items, isEmpty);
      final pair = view.pairs.single;
      expect(pair.evidence, PairEvidence.sameAmount);
      expect(pair.into!.isDismissed, isTrue);
      await expectLater(inbox.confirmAll([pair.out.id]), throwsA(isA<InboxException>()));
      expect(await live(), 0);
    });

    test('its own bank can be added after it was dismissed', () async {
      await ledger.removeAccount(primary);
      await inbox.ingest([debit, credit]);
      await dismissMoneyIn();
      await ledger.addAccount(kind: AccountKind.bank, name: 'Federal', bankCode: 'FEDBNK', last4: '2210');
      await addIndian();
      expect((await inbox.view()).pairs, hasLength(1));
    });

    test('saved by mistake, then undone: it is a self transfer', () async {
      await addIndian();
      await inbox.ingest([debit]);
      final id = (await inbox.pending()).single.id;
      await inbox.confirmAll([id]);
      await inbox.ingest([credit]);
      await inbox.undoConfirmAll([id]);
      expect((await inbox.view()).pairs, hasLength(1));
    });

    test('one arrival is used for one transfer, never for a later payment', () async {
      await addIndian();
      await inbox.ingest([debit, credit]);
      await inbox.dismissPair((await inbox.view()).pairs.single);
      await inbox.ingest([later]);
      final view = await inbox.view();
      expect(view.pairs, isEmpty);
      expect(view.items.single.state, InboxState.ready);
    });

    test('Undo brings back only what that dismiss took, and frees the arrival', () async {
      await addIndian();
      await inbox.ingest([debit, credit]);
      await dismissMoneyIn();
      final pair = (await inbox.view()).pairs.single;
      final dismissed = await inbox.dismissPair(pair);
      expect(dismissed, [pair.out.id]);
      await inbox.restorePair(pair, dismissed);
      expect((await inbox.pending()).single.id, pair.out.id);
      expect((await inbox.view()).pairs, hasLength(1));
    });

    test('keeping them separate makes it an ordinary payment', () async {
      await addIndian();
      await inbox.ingest([debit, credit]);
      await dismissMoneyIn();
      await inbox.keepAsPayment((await inbox.view()).pairs.single);
      expect((await inbox.view()).items.single.state, InboxState.ready);
    });

    test('a message ignored as not a payment is never the other half', () async {
      await addIndian();
      await inbox.ingest([credit]);
      await inbox.ignoreLike((await inbox.pending()).single.id);
      await inbox.ingest([debit]);
      expect((await inbox.view()).pairs, isEmpty);
    });
  });

  group('lent (30 Nov 2026)', () {
    late InboxItem item;

    setUp(() async {
      await inbox.ingest([primarySpend]);
      item = (await pending()).single;
      await inbox.markLent(item.id);
    });

    Matcher refused() => throwsA(isA<InboxException>());

    test('it stays in the inbox, kept apart and not counted', () async {
      final view = await inbox.view();
      expect(view.lent.single.id, item.id);
      expect(view.items, isEmpty);
      expect(view.count, 0);
      expect(await live(), 0);
    });

    test('nothing can save it as spending', () async {
      await expectLater(inbox.confirm(item.id), refused());
      await expectLater(inbox.confirmAll([item.id]), refused());
      await expectLater(
        inbox.confirm(
          item.id,
          expense: InboxExpense(
            amountPaise: item.amountPaise,
            method: PaymentMethod.upi,
            fundingAccountId: primary,
            categoryId: miscCategoryId,
            occurredAt: item.occurredAt,
          ),
        ),
        refused(),
      );
      await expectLater(inbox.markLent(item.id), refused());
      expect(await live(), 0);
    });

    test('Not lent asks about it again, once', () async {
      await inbox.unmarkLent(item.id);
      expect((await inbox.view()).items.single.state, InboxState.ready);
      await expectLater(inbox.unmarkLent(item.id), refused());
    });

    test('deleted and undone, it is still lent', () async {
      await inbox.deleteItem(item.id);
      expect((await inbox.view()).lent, isEmpty);
      await inbox.restore(item.id);
      expect((await inbox.view()).lent.single.id, item.id);
    });

    test('ignoring messages like it leaves it alone', () async {
      await inbox.ingest([
        sms(
          'VM-FEDBNK-S',
          'Rs 75.00 debited from your A/c XX2210 to VPA malabarcorn@okaxis on 14-11-2026 11:05. UPI Ref No 456712398766',
        ),
      ]);
      final other = (await inbox.view()).items.single;
      expect((await inbox.previewIgnore(other.id))!.others, 0);
      await inbox.ignoreLike(other.id);
      expect((await inbox.view()).lent.single.id, item.id);
    });

    test('only money out can be lent', () async {
      await inbox.ingest([sms('VM-FEDBNK-S', 'Rs 90.00 credited to your A/c XX2210. UPI Ref No 633400000009')]);
      await expectLater(inbox.markLent((await inbox.view()).items.single.id), refused());
    });
  });

  group('sent to your own name (30 Nov 2026)', () {
    // Indian Bank's wording, with every name and number made up. It names the
    // person and not the account, and the other bank sends nothing.
    IncomingSms sent(String to, {int n = 1}) => sms(
      'AD-INDBNK-S',
      'Sent Rs.150.00 from A/c *6630 on 14-11-26 to $to.RRN 63340000000$n.Avl Bal Rs.1234.50.'
          'Not you?SMS BLOCK to 9200000000-Indian Bank',
    );

    setUp(() async {
      await ledger.addAccount(kind: AccountKind.bank, name: 'Indian', bankCode: 'INDBNK', last4: '6630');
      await ProfileNameStore(db).save('Asha');
    });

    test('one message, part of the name: asked about, and never a one-tap save', () async {
      await inbox.ingest([sent('ASHA KUMAR')]);
      final view = await inbox.view();
      expect(view.items, isEmpty);
      final pair = view.pairs.single;
      expect(pair.into, isNull);
      expect(pair.kind, PairKind.transfer);
      expect(pair.evidence, PairEvidence.yourName);
      expect(pair.nameMatch, NameMatch.part);
      expect(pair.isSure, isFalse);
      await expectLater(inbox.confirm(pair.out.id), throwsA(isA<InboxException>()));
      await expectLater(inbox.confirmAll([pair.out.id]), throwsA(isA<InboxException>()));
      expect(await live(), 0);
    });

    test('the whole name is still asked about', () async {
      await ProfileNameStore(db).save('Asha Kumar');
      await inbox.ingest([sent('ASHA KUMAR')]);
      final pair = (await inbox.view()).pairs.single;
      expect(pair.nameMatch, NameMatch.full);
      expect(pair.isSure, isFalse);
    });

    test('before its bank is added, it is asked about too', () async {
      await inbox.ingest([
        sms('AD-HDFCBK-S', 'Sent Rs.90.00 from A/c *8124 on 14-11-26 to ASHA KUMAR.RRN 633400000009.'),
      ]);
      expect((await inbox.view()).pairs.single.out.accountId, isNull);
    });

    test('someone else is an ordinary payment', () async {
      await inbox.ingest([sent('RAVI STORES')]);
      expect((await inbox.view()).pairs, isEmpty);
    });

    test('a card payment to a shop with the same name is not a transfer', () async {
      await inbox.ingest([sms('AX-YESBNK-S', 'INR 80.00 spent on YES BANK Card X4417 @UPI_ASHA STORES 14-11-2026.')]);
      expect((await inbox.view()).items.single.state, InboxState.ready);
    });

    test('with both messages, the same reference makes it sure, so it is not asked', () async {
      await inbox.ingest([
        sent('ASHA KUMAR'),
        sms('AD-FEDBNK-S', 'Rs 150.00 credited to your A/c XX2210 on 14-11-2026. Ref No 633400000001'),
      ]);
      final view = await inbox.view();
      expect(view.isEmpty, isTrue);
      expect(view.ownTransfers, hasLength(1));
    });

    test('your name is stronger than a matching amount', () async {
      await inbox.ingest([
        sent('ASHA KUMAR'),
        sent('GROCER', n: 2),
        sms('AD-FEDBNK-S', 'Rs 150.00 credited to your A/c XX2210 on 14-11-2026.'),
      ]);
      final view = await inbox.view();
      expect(view.pairs.single.out.payee, 'ASHA KUMAR');
      expect(view.pairs.single.into, isNotNull);
      expect(view.items.single.state, InboxState.ready);
    });

    test('Yes, with its Undo: nothing is saved', () async {
      await inbox.ingest([sent('ASHA KUMAR')]);
      final pair = (await inbox.view()).pairs.single;
      final dismissed = await inbox.dismissPair(pair);
      expect(await inbox.pending(), isEmpty);
      await inbox.restorePair(pair, dismissed);
      expect((await inbox.view()).pairs, hasLength(1));
      expect(await live(), 0);
    });

    test('It is a payment: never asked again, even with a second message', () async {
      await inbox.ingest([sent('ASHA KUMAR')]);
      final pair = (await inbox.view()).pairs.single;
      await inbox.keepAsPayment(pair);
      expect((await inbox.view()).items.single.state, InboxState.ready);
      await inbox.ingest([sms('AD-FEDBNK-S', 'Rs 150.00 credited to your A/c XX2210 on 14-11-2026.')]);
      final view = await inbox.view();
      expect(view.pairs, isEmpty);
      expect(view.items.firstWhere((i) => i.kind == InboxKind.spend).state, InboxState.ready);
      await inbox.undoKeepAsPayment(pair);
      expect((await inbox.view()).pairs, hasLength(1));
    });

    test('changing your name checks what already waits', () async {
      await ProfileNameStore(db).save('Ravi');
      await inbox.ingest([sent('ASHA KUMAR')]);
      final seen = <int>[];
      final sub = inbox.watchView().listen((view) => seen.add(view.pairs.length));
      await pumpEventQueue();
      await ProfileNameStore(db).save('Asha');
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.first, 0);
      expect(seen.last, 1);
    });
  });
}
