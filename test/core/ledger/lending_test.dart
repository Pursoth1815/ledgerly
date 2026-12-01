import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_rules.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/ledger/lending_types.dart';

/// Lending (proposal section 6). Every name and amount is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late String primary;
  late String savings;
  late String kiwi; // a credit card
  var now = DateTime(2026, 11, 17, 12);

  Matcher fails(LedgerFailure failure) => throwsA(isA<LedgerException>().having((e) => e.failure, 'failure', failure));
  DateTime day(int d, [int hour = 10]) => DateTime(2026, 11, d, hour);

  setUp(() async {
    now = DateTime(2026, 11, 17, 12);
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

  Future<String> lend(int paise, {String to = 'Arun', int on = 3, String? from, String? about}) => ledger.recordLoan(
    person: to,
    amountPaise: paise,
    fromAccountId: from ?? primary,
    occurredAt: day(on),
    about: about,
  );
  Future<LendingPerson> person([String name = 'Arun']) async =>
      (await ledger.lending()).people.singleWhere((p) => p.name == name);
  Future<String> payBack(int paise, {int on = 10, String? loanId, String? into}) async => ledger.recordRepayment(
    personId: (await person()).id,
    amountPaise: paise,
    toAccountId: into ?? savings,
    occurredAt: day(on),
    loanId: loanId,
  );

  test('a loan and a repayment keep the bank they used, as a label', () async {
    await lend(500000, about: 'Bike repair');
    await payBack(140000);
    final arun = await person();
    expect(arun.owedPaise, 360000);
    expect((arun.lentPaise, arun.backPaise), (500000, 140000));
    expect(
      [for (final e in arun.entries) (e.kind, e.amountPaise, e.account?.nickname, e.owedAfterPaise)],
      [(TransactionKind.loan, 500000, 'Primary', 500000), (TransactionKind.repayment, 140000, 'Savings', 360000)],
    );
    expect(arun.entries.first.about, 'Bike repair');
    expect(arun.lastRepayment?.amountPaise, 140000);
  });

  test('a removed bank still shows its name, and new lending cannot use it', () async {
    final loan = await lend(50000);
    await ledger.removeAccount(primary);
    expect((await person()).entries.single.account?.nickname, 'Primary');
    await ledger.editLoan(loan, amountPaise: 60000, fromAccountId: primary, occurredAt: day(3));
    expect((await person()).owedPaise, 60000);
    await expectLater(lend(11000), fails(LedgerFailure.accountRemoved));
  });

  test('lending never changes any spending total', () async {
    await ledger.recordExpense(
      amountPaise: 6200,
      method: PaymentMethod.upi,
      fundingAccountId: primary,
      categoryId: 'category-food',
      occurredAt: day(2),
    );
    Future<Object> totals() async {
      final report = await ledger.watchSpending(DateTime(2026, 11), DateTime(2026, 12)).first;
      return [
        report.totalPaise,
        report.entries.length,
        report.byAccount,
        report.byCategory,
        report.byMethod,
        await ledger.watchMonthSpending(DateTime(2026, 11)).first,
        await ledger.watchCategorySpending(DateTime(2026, 11)).first,
      ].toString();
    }

    final before = await totals();
    await lend(500000);
    await lend(70000, from: SystemAccounts.cash);
    expect(await totals(), before);
    await payBack(140000);
    await payBack(11000, into: SystemAccounts.cash);
    expect(await totals(), before);
    await ledger.writeOff((await person()).id);
    expect(await totals(), before);
  });

  test('the method follows the account, and a card is refused', () async {
    Future<String?> method(String id) async =>
        (await (db.select(db.ledgerTransactions)..where((t) => t.id.equals(id))).getSingle()).paymentMethod;
    expect(await method(await lend(100)), 'upi');
    expect(await method(await lend(100, from: SystemAccounts.cash)), 'cash');
    Future<String> said(PaymentMethod method, String from) =>
        ledger.recordLoan(person: 'Arun', amountPaise: 100, fromAccountId: from, occurredAt: day(3), method: method);
    expect(await method(await said(PaymentMethod.netBanking, primary)), 'net_banking');
    // What the SMS said does not fit an account the owner picked instead.
    expect(await method(await said(PaymentMethod.netBanking, SystemAccounts.cash)), 'cash');
    expect(await method(await said(PaymentMethod.creditCard, primary)), 'upi');
    await expectLater(lend(100, from: kiwi), fails(LedgerFailure.wrongShape));
  });

  test('nothing is kept when a loan cannot be saved', () async {
    await expectLater(lend(50000, from: kiwi), fails(LedgerFailure.wrongShape));
    await expectLater(lend(0), fails(LedgerFailure.invalidAmount));
    await expectLater(lend(100, to: '  '), fails(LedgerFailure.invalidPerson));
    expect(await db.select(db.people).get(), isEmpty);
    expect(await db.select(db.loans).get(), isEmpty);
  });

  test('the same name, however it is typed, is one person', () async {
    await lend(11000, to: 'Arun Kumar');
    await lend(19000, to: '  arun   KUMAR ');
    expect((await person('Arun Kumar')).owedPaise, 30000);
    expect((await ledger.lending()).people, hasLength(1));
  });

  group('paying back', () {
    test('the oldest loan first, then the next, whatever order they were added in', () async {
      await lend(600000, on: 5, about: 'Rent');
      await lend(500000, on: 2, about: 'Bike');
      await payBack(550000);
      final arun = await person();
      expect([for (final l in arun.open) (l.entry.about, l.leftPaise)], [('Rent', 550000)]);
      expect(arun.entries.last.shares.values, [500000, 50000]);
      // A closed loan is out of both figures, so they still differ by what is owed.
      expect((arun.lentPaise, arun.backPaise, arun.owedPaise), (600000, 50000, 550000));
    });

    test('a chosen loan first, and the rest from the oldest', () async {
      await lend(500000, on: 2, about: 'Bike');
      await lend(600000, on: 5, about: 'Rent');
      final rent = (await person()).open.last.id;
      await payBack(610000, loanId: rent);
      expect([for (final l in (await person()).open) (l.entry.about, l.leftPaise)], [('Bike', 490000)]);
    });

    test('never more than is owed', () async {
      await lend(50000);
      await expectLater(payBack(50001), fails(LedgerFailure.moreThanOwed));
      await payBack(50000);
      expect((await person()).owedPaise, 0);
      expect((await ledger.lending()).settled.single.name, 'Arun');
      await expectLater(payBack(1), fails(LedgerFailure.moreThanOwed));
    });

    test('never before the loan, but any time on the same day', () async {
      await lend(50000, on: 5);
      await expectLater(payBack(1100, on: 4), fails(LedgerFailure.beforeLoan));
      await ledger.recordRepayment(
        personId: (await person()).id,
        amountPaise: 1100,
        toAccountId: savings,
        occurredAt: day(5, 8),
      );
      // Shown after its loan, so what was owed never goes below zero.
      expect([for (final e in (await person()).entries) e.owedAfterPaise], [50000, 48900]);
    });

    test('a loan made later does not count towards an earlier repayment', () async {
      await lend(30000, on: 2);
      await lend(40000, on: 12);
      await expectLater(payBack(50000, on: 8), fails(LedgerFailure.beforeLoan));
      // A chosen loan that is too late is refused. Another is never paid
      // instead of it.
      final later = (await person()).open.last.id;
      await expectLater(payBack(1100, on: 8, loanId: later), fails(LedgerFailure.beforeLoan));
      await payBack(30000, on: 8);
      expect([for (final e in (await person()).entries) e.owedAfterPaise], [30000, 0, 40000]);
    });

    test('shares are checked one by one', () {
      final open = [(id: 'a', left: 300), (id: 'closed', left: 0), (id: 'b', left: 200)];
      expect(shareRepayment(300, open), {'a': 300});
      expect(shareRepayment(301, open), {'a': 300, 'b': 1});
      expect(shareRepayment(201, open, first: 'b'), {'b': 200, 'a': 1});
      expect(() => shareRepayment(501, open), fails(LedgerFailure.moreThanOwed));
    });
  });

  group('corrections', () {
    test('a loan can change, but never below what came back, or to a later day', () async {
      final id = await lend(50000, about: 'Bike');
      await payBack(20000);
      Future<void> edit(int paise, {int on = 3}) =>
          ledger.editLoan(id, amountPaise: paise, fromAccountId: savings, occurredAt: day(on), about: 'Bike repair');
      await expectLater(edit(19999), fails(LedgerFailure.moreThanOwed));
      await expectLater(edit(50000, on: 11), fails(LedgerFailure.beforeLoan));
      expect((await person()).owedPaise, 30000);
      await edit(20000);
      final loan = (await person()).entries.first;
      expect((loan.about, loan.account?.nickname, loan.isEdited), ('Bike repair', 'Savings', true));
      expect((await person()).owedPaise, 0);
      // Undo brings back what it was for, and the bank.
      await ledger.undo(id, expectedRevision: loan.revision);
      final undone = (await person()).entries.first;
      expect((undone.about, undone.account?.nickname, undone.isEdited), ('Bike', 'Primary', false));
    });

    test('a loan with a repayment cannot be deleted or undone until that goes', () async {
      final loan = await lend(50000);
      final back = await payBack(20000);
      await expectLater(ledger.delete(loan), fails(LedgerFailure.loanHasRepayments));
      await expectLater(ledger.undo(loan, expectedRevision: 1), fails(LedgerFailure.loanHasRepayments));
      expect((await person()).owedPaise, 30000);
      await ledger.delete(back);
      await ledger.delete(loan);
      expect((await ledger.lending()).people, isEmpty);
      await ledger.undo(loan, expectedRevision: 2);
      expect((await person()).owedPaise, 50000);
    });

    test('a repayment can change, and what it paid is shared again', () async {
      await lend(30000, on: 2);
      await lend(40000, on: 3);
      final id = await payBack(11000);
      Future<void> edit(int paise, {String? loanId, int on = 10}) => ledger.editRepayment(
        id,
        amountPaise: paise,
        toAccountId: SystemAccounts.cash,
        occurredAt: day(on),
        loanId: loanId,
      );
      await edit(70000);
      expect((await person()).owedPaise, 0);
      await expectLater(edit(70001), fails(LedgerFailure.moreThanOwed));
      await expectLater(edit(70000, on: 2), fails(LedgerFailure.beforeLoan));
      await edit(11000);
      final second = (await person()).open.last.id;
      await edit(11000, loanId: second);
      expect((await person()).entries.last.shares, {second: 11000});
      expect((await person()).entries.last.account?.id, SystemAccounts.cash);
    });

    test('changing only the bank keeps what a repayment paid', () async {
      await lend(30000, on: 2);
      await lend(40000, on: 3);
      final second = (await person()).open.last.id;
      final id = await payBack(45000, loanId: second);
      final shares = (await person()).entries.last.shares;
      await ledger.editRepayment(id, amountPaise: 45000, toAccountId: primary, occurredAt: day(11));
      expect((await person()).entries.last.shares, shares);
      expect((await person()).entries.last.account?.nickname, 'Primary');
    });

    test('undoing a delete never brings back more than is owed', () async {
      await lend(50000);
      final first = await payBack(40000);
      await ledger.delete(first);
      await payBack(30000);
      await expectLater(ledger.undo(first, expectedRevision: 2), fails(LedgerFailure.moreThanOwed));
      expect((await person()).owedPaise, 20000);
    });

    test('a loan, a repayment and an expense are never taken for each other', () async {
      final loan = await lend(50000);
      final back = await payBack(11000);
      Future<void> asLoan(String id) =>
          ledger.editLoan(id, amountPaise: 100, fromAccountId: primary, occurredAt: day(3));
      Future<void> asRepayment(String id) =>
          ledger.editRepayment(id, amountPaise: 100, toAccountId: primary, occurredAt: day(10));
      await expectLater(asLoan(back), fails(LedgerFailure.notFound));
      await expectLater(asRepayment(loan), fails(LedgerFailure.notFound));
      expect(await ledger.getExpense(loan), isNull);
      expect(await ledger.getRefund(back), isNull);
    });
  });

  group('write-off', () {
    test('closes what is left in every loan, is not a repayment, and can be undone', () async {
      await lend(30000, on: 2);
      await lend(40000, on: 3);
      await payBack(11000);
      final arun = await person();
      final id = await ledger.writeOff(arun.id);
      final after = await person();
      expect((after.owedPaise, after.lastRepayment?.amountPaise), (0, 11000));
      expect((after.entries.last.kind, after.entries.last.amountPaise), (TransactionKind.writeOff, 59000));
      expect(after.entries.last.account, isNull);
      await expectLater(ledger.writeOff(arun.id), fails(LedgerFailure.invalidAmount));
      await ledger.undo(id, expectedRevision: 1);
      expect((await person()).owedPaise, 59000);
    });

    test('a new loan after it is owed on its own', () async {
      await lend(30000, on: 2);
      await ledger.writeOff((await person()).id);
      now = DateTime(2026, 11, 20, 12);
      await lend(5000, on: 20);
      final arun = await person();
      expect((arun.lentPaise, arun.backPaise, arun.owedPaise), (5000, 0, 5000));
    });
  });

  test('the largest amount is first, and everyone is separate', () async {
    await lend(70000, to: 'Divya');
    await lend(960000, to: 'Arun');
    await lend(210000, to: 'Karthik');
    final report = await ledger.lending();
    expect([for (final p in report.owing) p.name], ['Arun', 'Karthik', 'Divya']);
    expect(report.owedPaise, 1240000);
    final karthik = report.people.singleWhere((p) => p.name == 'Karthik');
    await expectLater(
      ledger.recordRepayment(personId: karthik.id, amountPaise: 210001, toAccountId: savings, occurredAt: day(10)),
      fails(LedgerFailure.moreThanOwed),
    );
  });

  test('screens hear every change', () async {
    final seen = <int>[];
    final watching = ledger.watchLending().listen((report) => seen.add(report.owedPaise));
    addTearDown(watching.cancel);
    await pumpEventQueue();
    await lend(50000);
    await pumpEventQueue();
    await payBack(20000);
    await pumpEventQueue();
    expect(seen.first, 0);
    expect(seen, contains(50000));
    expect(seen.last, 30000);
  });

  test('the health check finds a loan paid back by more than was lent', () async {
    await lend(50000);
    final back = await payBack(20000);
    final loan = (await person()).open.single.id;
    Future<void> force(int paise) async {
      await db.customStatement('UPDATE postings SET amount_paise = ? WHERE transaction_id = ? AND account_id = ?', [
        -paise,
        back,
        loan,
      ]);
      await db.customStatement('UPDATE postings SET amount_paise = ? WHERE transaction_id = ? AND account_id = ?', [
        paise,
        back,
        savings,
      ]);
    }

    await force(50001);
    expect(await ledger.healthCheck(), ['$loan ledger.more_than_owed']);
    await force(20000);
  });
}
