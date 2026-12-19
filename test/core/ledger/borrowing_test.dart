import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_rules.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/ledger/lending_types.dart';

/// Money the owner borrowed, and dues offset per person (Phase 11, part 3,
/// round 48). Every name and amount is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late String primary;
  late String savings;
  late String kiwi; // a credit card
  var now = DateTime(2026, 12, 19, 12);

  Matcher fails(LedgerFailure failure) => throwsA(isA<LedgerException>().having((e) => e.failure, 'failure', failure));
  DateTime day(int d, [int hour = 10]) => DateTime(2026, 12, d, hour);

  setUp(() async {
    now = DateTime(2026, 12, 19, 12);
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    savings = await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '8124');
    kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty, reason: 'every test must leave the ledger healthy');
    await db.close();
  });

  Future<String> lend(int paise, {String to = 'Arun', int on = 3}) =>
      ledger.recordLoan(person: to, amountPaise: paise, fromAccountId: primary, occurredAt: day(on));
  Future<String> borrow(int paise, {String from = 'Arun', int on = 5, String? into, String? about}) =>
      ledger.recordBorrow(
        person: from,
        amountPaise: paise,
        intoAccountId: into ?? savings,
        occurredAt: day(on),
        about: about,
      );
  Future<LendingPerson> person([String name = 'Arun']) async =>
      (await ledger.lending()).people.singleWhere((p) => p.name == name);
  Future<String> payBack(int paise, {int on = 12, String? debtId, String? from}) async => ledger.recordPayBack(
    personId: (await person()).id,
    amountPaise: paise,
    fromAccountId: from ?? primary,
    occurredAt: day(on),
    debtId: debtId,
  );
  Future<String> received(int paise, {int on = 12}) async => ledger.recordRepayment(
    personId: (await person()).id,
    amountPaise: paise,
    toAccountId: savings,
    occurredAt: day(on),
  );

  test('a borrowing and money paid back keep the bank they used, as a label', () async {
    await borrow(640000, about: 'Trip advance');
    await payBack(120000);
    final arun = await person();
    expect((arun.youOwePaise, arun.owedPaise), (520000, 0));
    expect((arun.borrowedPaise, arun.paidBackPaise), (640000, 120000));
    expect(
      [for (final e in arun.entries) (e.kind, e.amountPaise, e.account?.nickname, e.owedAfterPaise)],
      [(TransactionKind.borrow, 640000, 'Savings', -640000), (TransactionKind.payBack, 120000, 'Primary', -520000)],
    );
    expect(arun.entries.first.about, 'Trip advance');
    expect(arun.hasBorrowed, isTrue);
  });

  test('what was lent and borrowed offset each other into one amount', () async {
    await lend(240000, on: 3);
    await borrow(640000, on: 5);
    final arun = await person();
    expect((arun.owedPaise, arun.youOwePaise), (0, 400000));
    expect(arun.open, isEmpty, reason: 'the loan is offset in full');
    expect([for (final d in arun.debts) d.leftPaise], [400000]);
    expect(arun.entries.last.owedAfterPaise, -400000);
    final report = await ledger.lending();
    expect([for (final p in report.owed) p.name], ['Arun']);
    expect(report.owing, isEmpty);
    expect((report.owedPaise, report.youOwePaise), (0, 400000));
  });

  test('paying back the offset amount settles both sides', () async {
    await lend(240000, on: 3);
    await borrow(640000, on: 5);
    await payBack(400000);
    final arun = await person();
    expect((arun.owedPaise, arun.youOwePaise), (0, 0));
    expect(arun.open, isEmpty);
    expect(arun.debts, isEmpty);
    expect((await ledger.lending()).settled.single.name, 'Arun');
  });

  test('money paid back is never more than is owed once offset, either way', () async {
    await lend(500000, on: 3);
    await borrow(200000, on: 5);
    // Arun owes ₹3,000 once offset, so the owner owes him nothing.
    await expectLater(payBack(13000), fails(LedgerFailure.moreThanOwed));
    await expectLater(received(350000), fails(LedgerFailure.moreThanOwed));
    await received(300000);
    final arun = await person();
    expect((arun.owedPaise, arun.youOwePaise), (0, 0));
  });

  test('writing off takes off what was borrowed, and only from the loans', () async {
    await lend(500000, on: 3);
    await borrow(200000, on: 5);
    await ledger.writeOff((await person()).id);
    final arun = await person();
    expect((arun.owedPaise, arun.youOwePaise), (0, 0));
    expect(arun.entries.last.amountPaise, 300000);
  });

  test('a debt is never written off', () async {
    await borrow(200000);
    await expectLater(ledger.writeOff((await person()).id), fails(LedgerFailure.invalidAmount));
  });

  test('borrowing and paying back never change any spending total', () async {
    await ledger.recordExpense(
      amountPaise: 6200,
      method: PaymentMethod.upi,
      fundingAccountId: primary,
      categoryId: 'category-food',
      occurredAt: day(2),
    );
    Future<Object> totals() async {
      final report = await ledger.watchSpending(DateTime(2026, 12), DateTime(2027)).first;
      return [
        report.totalPaise,
        report.entries.length,
        report.byAccount,
        report.byCategory,
        report.byMethod,
        await ledger.watchMonthSpending(DateTime(2026, 12)).first,
        await ledger.watchCategorySpending(DateTime(2026, 12)).first,
      ].toString();
    }

    final before = await totals();
    await borrow(640000);
    await borrow(70000, into: SystemAccounts.cash);
    expect(await totals(), before);
    await payBack(120000);
    await payBack(11000, from: SystemAccounts.cash);
    expect(await totals(), before);
  });

  test('the method follows the account, and a card is refused', () async {
    Future<String?> method(String id) async =>
        (await (db.select(db.ledgerTransactions)..where((t) => t.id.equals(id))).getSingle()).paymentMethod;
    expect(await method(await borrow(100)), 'upi');
    expect(await method(await borrow(100, into: SystemAccounts.cash)), 'cash');
    await expectLater(borrow(100, into: kiwi), fails(LedgerFailure.wrongShape));
    await expectLater(payBack(100, from: kiwi), fails(LedgerFailure.wrongShape));
  });

  test('the oldest borrowing is paid back first, or the one chosen', () async {
    final first = await borrow(100000, on: 4);
    final second = await borrow(50000, on: 6);
    final report = await ledger.lending();
    final (firstDebt, secondDebt) = (report.entry(first)!.shares.keys.single, report.entry(second)!.shares.keys.single);
    await payBack(30000, debtId: secondDebt);
    await payBack(40000);
    expect([for (final d in (await person()).debts) (d.id, d.leftPaise)], [(firstDebt, 60000), (secondDebt, 20000)]);
  });

  test('a borrowing can change, but never below what was paid back, or to a later day', () async {
    final id = await borrow(100000, on: 5);
    await payBack(60000, on: 12);
    await expectLater(
      ledger.editBorrow(id, amountPaise: 50000, intoAccountId: savings, occurredAt: day(5)),
      fails(LedgerFailure.moreThanOwed),
    );
    await expectLater(
      ledger.editBorrow(id, amountPaise: 100000, intoAccountId: savings, occurredAt: day(13)),
      fails(LedgerFailure.beforeLoan),
    );
    await ledger.editBorrow(id, amountPaise: 90000, intoAccountId: primary, occurredAt: day(4), about: 'Rent');
    final arun = await person();
    expect(arun.youOwePaise, 30000);
    expect(arun.entries.first.about, 'Rent');
    expect(arun.entries.first.isEdited, isTrue);
  });

  test('a borrowing with money paid back cannot be deleted until that goes', () async {
    final id = await borrow(100000);
    final back = await payBack(20000);
    await expectLater(ledger.delete(id), fails(LedgerFailure.loanHasRepayments));
    await ledger.delete(back);
    await ledger.delete(id);
    expect((await ledger.lending()).people, isEmpty);
  });

  test('money paid back can change, never past what is owed once offset', () async {
    await lend(100000, on: 3);
    await borrow(400000, on: 5);
    final id = await payBack(130000);
    await expectLater(
      ledger.editPayBack(id, amountPaise: 310000, fromAccountId: primary, occurredAt: day(12)),
      fails(LedgerFailure.moreThanOwed),
    );
    await ledger.editPayBack(id, amountPaise: 300000, fromAccountId: savings, occurredAt: day(12));
    final arun = await person();
    expect((arun.owedPaise, arun.youOwePaise), (0, 0));
  });

  test('money paid back is never dated before the borrowing', () async {
    await borrow(100000, on: 10);
    await expectLater(payBack(13000, on: 9), fails(LedgerFailure.beforeLoan));
  });

  test('an SMS for money in finds a borrowing typed in by hand, and money out a pay back', () async {
    final id = await borrow(64000, into: savings);
    expect(await ledger.recordedLike(amountPaise: 64000, accountId: savings, around: day(5), moneyIn: true), [id]);
    final back = await payBack(64000, from: primary);
    expect(await ledger.recordedLike(amountPaise: 64000, accountId: primary, around: day(12)), [back]);
  });

  test('the shapes of a borrowing and of money paid back', () {
    const kinds = {'bank': AccountKind.bank, 'debt': AccountKind.debt, 'loan': AccountKind.loan};
    LedgerEntry entry(TransactionKind kind, Map<String, int> postings) =>
        LedgerEntry(kind: kind, method: PaymentMethod.upi, occurredAt: day(5), postings: postings);
    checkEntry(entry(TransactionKind.borrow, {'bank': 100, 'debt': -100}), kinds);
    checkEntry(entry(TransactionKind.payBack, {'bank': -100, 'debt': 100}), kinds);
    for (final (kind, postings) in [
      (TransactionKind.borrow, {'bank': -100, 'debt': 100}),
      (TransactionKind.borrow, {'bank': 100, 'loan': -100}),
      (TransactionKind.payBack, {'bank': 100, 'debt': -100}),
      (TransactionKind.payBack, {'bank': -100, 'loan': 100}),
    ]) {
      expect(() => checkEntry(entry(kind, postings), kinds), throwsA(isA<LedgerException>()), reason: '$postings');
    }
  });
}
