import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/payment_notices.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/paid_expenses.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';

/// "Is this the same payment?" (mockup 26e, Phase 12, part 1, PR B): one
/// payment told twice never counts twice. Every name and digit is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late TasksEngine tasks;
  late PaidExpenses paid;
  late String primary;
  late DateTime now;
  final sipDay = DateTime(2026, 11, 11, 10);

  IncomingSms sip(DateTime at, {String amount = '1749.91', String fund = 'Lake Fund'}) => IncomingSms(
    address: 'VM-LAKEMF-S',
    body:
        'Dear Investor, Payment of Rs. $amount towards your SIP installment in scheme $fund - (G) has been received '
        'and 8.421 units are allotted in Folio 1000001 at NAV of Rs.20${at.month}.${at.day}.',
    receivedAt: at,
  );
  IncomingSms debit(DateTime at, {int rupees = 1750}) => IncomingSms(
    address: 'AD-FEDBNK-S',
    body:
        'Rs $rupees.00 debited from A/c XX2210 on ${at.day.toString().padLeft(2, '0')}-11-2026 via NACH mandate. '
        'Bal Rs 9000.00',
    receivedAt: at,
  );
  Future<List<InboxItem>> ready() async => (await inbox.view()).items;

  setUp(() async {
    now = sipDay;
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    inbox = CaptureInboxEngine(db, ledger, clock: () => now);
    tasks = TasksEngine(db, clock: () => now);
    paid = PaidExpenses(tasks, ledger);
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  Future<int> spent() async => (await ledger.spending(DateTime(2026, 11), DateTime(2026, 12))).totalPaise;

  test('a SIP comes as a payment for Investments, with its stamp duty', () async {
    await inbox.ingest([sip(sipDay)]);
    final item = (await ready()).single;
    expect((item.kind, item.amountPaise, item.payee), (InboxKind.spend, 175000, 'Lake Fund'));
    expect((item.categoryId, item.accountId, item.state), (investmentsCategoryId, primary, InboxState.ready));
  });

  test('a PLI premium comes as a payment for Insurance', () async {
    await inbox.ingest([
      IncomingSms(
        address: 'VM-INPOST-S',
        body:
            'Dear Customer, Premium Rs.640.00 for PLI Policy No TN-0001 for 11/2026 received by Hill HO on 10/11/2026 '
            'under receipt No 0001 - India Post',
        receivedAt: sipDay,
      ),
    ]);
    final item = (await ready()).single;
    expect((item.kind, item.amountPaise, item.categoryId), (InboxKind.spend, 64000, insuranceCategoryId));
  });

  test('with two banks the account is asked once for each SIP, then remembered', () async {
    final spare = await ledger.addAccount(kind: AccountKind.bank, name: 'Spare', bankCode: 'ICICIT', last4: '8640');
    await inbox.ingest([sip(sipDay)]);
    final first = (await ready()).single;
    expect(first.reasons, [LookReason.unknownAccount]);
    expect(lookQuestion(first, first.reasons.single), 'Which account was it?');
    await inbox.confirm(
      first.id,
      expense: InboxExpense(
        amountPaise: 175000,
        method: PaymentMethod.autoDebit,
        fundingAccountId: spare,
        categoryId: investmentsCategoryId,
        occurredAt: sipDay,
        merchant: 'Lake Fund',
      ),
    );
    now = DateTime(2026, 12, 11, 10);
    await inbox.ingest([sip(now), sip(now, fund: 'Hill Fund')]);
    final next = {for (final item in await ready()) item.payee: item.accountId};
    expect(next, {'Lake Fund': spare, 'Hill Fund': null});
  });

  group("the bank's debit after the SIP was saved", () {
    late String saved;
    setUp(() async {
      await inbox.ingest([sip(sipDay)]);
      saved = await inbox.confirm((await ready()).single.id);
      now = DateTime(2026, 11, 13, 9);
      await inbox.ingest([debit(now)]);
    });

    test('is asked about, and has no Looks Good', () async {
      final view = await inbox.view();
      expect(view.items, isEmpty);
      expect((view.count, view.same.single.saved.id), (1, saved));
      await expectLater(inbox.confirm(view.same.single.item.id), throwsA(isA<InboxException>()));
      final notice = noticesOf(view, accounts: const {}, categories: const {}).single.notice;
      expect(notice.status, startsWith('Same payment?'));
    });

    test('Yes adds nothing, and Undo asks again', () async {
      final same = (await inbox.view()).same.single;
      await inbox.linkSame(same.item.id, saved);
      expect((await inbox.view()).isEmpty, isTrue);
      expect(await spent(), 175000);
      await inbox.undoLinkSame(same.item.id);
      expect((await inbox.view()).same, hasLength(1));
    });

    test('No makes it a payment of its own, and does not ask again', () async {
      await inbox.keepSeparate((await inbox.view()).same.single.item.id);
      final view = await inbox.view();
      expect(view.same, isEmpty);
      await inbox.confirm(view.items.single.id);
      expect(await spent(), 350000);
    });

    test('once Yes was said, the next debit of that amount is a new payment', () async {
      await inbox.linkSame((await inbox.view()).same.single.item.id, saved);
      now = DateTime(2026, 11, 14, 9);
      await inbox.ingest([debit(now)]);
      expect((await inbox.view()).same, isEmpty);
      expect(await ready(), hasLength(1));
    });
  });

  test("the SIP's own message after the bank's debit was saved asks too", () async {
    await inbox.ingest([debit(sipDay)]);
    final saved = await inbox.confirm((await ready()).single.id);
    now = DateTime(2026, 11, 13, 9);
    await inbox.ingest([sip(now)]);
    expect((await inbox.view()).same.single.saved.id, saved);
  });

  test('both waiting: Looks Good all saves one and asks about the other', () async {
    await inbox.ingest([sip(sipDay)]);
    now = DateTime(2026, 11, 13, 9);
    await inbox.ingest([debit(now)]);
    final done = await inbox.confirmAll([for (final item in await ready()) item.id]);
    expect(done, hasLength(1));
    expect((await inbox.view()).same, hasLength(1));
    expect(await spent(), 175000);
  });

  test('two SIPs of one amount on one day are two payments', () async {
    await inbox.ingest([sip(sipDay), sip(sipDay, fund: 'Hill Fund')]);
    expect(await inbox.confirmAll([for (final item in await ready()) item.id]), hasLength(2));
    expect(await spent(), 350000);
  });

  test('two bank messages of one amount are two payments', () async {
    await inbox.ingest([debit(sipDay)]);
    await inbox.confirm((await ready()).single.id);
    now = DateTime(2026, 11, 13, 9);
    await inbox.ingest([debit(now)]);
    expect((await inbox.view()).same, isEmpty);
    expect(await ready(), hasLength(1));
  });

  test('a payment saved with Paid, and its debit days later', () async {
    final id = await tasks.add(
      TaskInput(title: 'Lake Fund SIP', due: sipDay, repeat: TaskRepeat.monthly, amountPaise: 175000),
    );
    Future<String> type({String? as}) => ledger.recordExpense(
      id: as,
      amountPaise: 175000,
      method: PaymentMethod.upi,
      fundingAccountId: primary,
      categoryId: investmentsCategoryId,
      occurredAt: sipDay,
      merchant: 'Lake Fund SIP',
    );
    final saved = await type(as: await tasks.linkExpense(id));
    await paid.sync();
    now = DateTime(2026, 11, 14, 9);
    await inbox.ingest([debit(now)]);
    expect((await inbox.view()).same.single.saved.id, saved);

    // An ordinary expense typed in days before is not asked about.
    await ledger.delete(saved);
    await paid.sync();
    await type();
    await tasks.delete(id);
    expect((await inbox.view()).same, isEmpty);
  });

  test('a debit more than 7 days later is not the same payment', () async {
    await inbox.ingest([sip(sipDay)]);
    await inbox.confirm((await ready()).single.id);
    now = DateTime(2026, 11, 19, 9);
    await inbox.ingest([debit(now)]);
    expect((await inbox.view()).same, isEmpty);
  });
}
