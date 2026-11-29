import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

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

  Future<List<InboxItem>> pending() => inbox.watchPending().first;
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
    final batch = await inbox.pendingInBatch('b1');
    expect(batch, hasLength(2));
    await inbox.confirm(batch.first.id);
    expect(await inbox.pendingInBatch('b1'), hasLength(1));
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
}
