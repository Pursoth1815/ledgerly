import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// The pension's monthly APY message comes to review as an Investments
/// payment (owner, 12 Dec 2026). Every digit and name is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String salary;
  final at = DateTime(2026, 12, 3, 10, 4);

  IncomingSms apy(String month, DateTime when) => IncomingSms(
    address: 'VM-PENSON-S',
    body:
        'APY(PRANXX0001) Contribution of Rs.210.00 for $month credited to your PRAN. '
        'More details at https://example.com/x -Protean',
    receivedAt: when,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => at);
    await ledger.ensureDefaults();
    salary = await ledger.addAccount(kind: AccountKind.bank, name: 'Salary', bankCode: 'HDFCBK', last4: '5520');
    inbox = CaptureInboxEngine(db, ledger, clock: () => at.add(const Duration(minutes: 5)));
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  test('with one bank account, it waits with Looks Good: Investments, by auto-debit', () async {
    await inbox.ingest([apy('Dec-2026', at)]);
    final item = (await inbox.pending()).single;
    expect((item.kind, item.amountPaise, item.payee), (InboxKind.spend, 21000, 'APY contribution'));
    expect((item.accountId, item.categoryId, item.method), (salary, investmentsCategoryId, PaymentMethod.autoDebit));
    expect(item.reasons, isEmpty, reason: 'nothing to check: Looks Good');
    await inbox.confirm(item.id);
    final saved = (await ledger.getExpense(item.transactionId))!;
    expect((saved.fundingAccountId, saved.categoryId), (salary, investmentsCategoryId));
  });

  test('with more bank accounts, the first is picked on Review, and the next month follows it', () async {
    await ledger.addAccount(kind: AccountKind.bank, name: 'Spare', bankCode: 'ICICIT', last4: '8640');
    await inbox.ingest([apy('Nov-2026', at.subtract(const Duration(days: 30)))]);
    final first = (await inbox.pending()).single;
    expect(first.accountId, isNull);
    expect(first.reasons, [LookReason.unknownAccount]);
    await inbox.confirm(
      first.id,
      expense: InboxExpense(
        amountPaise: first.amountPaise,
        method: PaymentMethod.autoDebit,
        fundingAccountId: salary,
        categoryId: investmentsCategoryId,
        occurredAt: first.occurredAt,
        merchant: 'APY contribution',
      ),
    );

    await inbox.ingest([apy('Dec-2026', at)]);
    final next = (await inbox.pending()).single;
    expect((next.accountId, next.categoryId), (salary, investmentsCategoryId));
    expect(next.reasons, isEmpty);
  });

  test('an account added later is picked up when it is the only one', () async {
    await ledger.removeAccount(salary);
    await inbox.ingest([apy('Dec-2026', at)]);
    expect((await inbox.pending()).single.accountId, isNull);
    final later = await ledger.addAccount(kind: AccountKind.bank, name: 'Main', bankCode: 'HDFCBK', last4: '7781');
    await inbox.rematch();
    expect((await inbox.pending()).single.accountId, later);
  });

  test("a bank's own APY debit is still not read: the pension's message tells it", () async {
    await inbox.ingest([
      IncomingSms(
        address: 'AD-HDFCBK-S',
        body: 'Rs 210.00 debited from A/c XX5520 towards APY contribution.',
        receivedAt: at,
      ),
    ]);
    expect(await inbox.pending(), isEmpty);
  });
}
