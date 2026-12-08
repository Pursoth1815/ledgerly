import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// Accounts and cards, and the live reads behind their screen (proposal
/// section 4). Amounts are in paise: ₹62 is 6200. Names and digits are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  var now = DateTime.utc(2026, 11, 17, 12);
  const food = 'category-food';
  const cash = SystemAccounts.cash;

  Matcher fails(LedgerFailure failure) => throwsA(isA<LedgerException>().having((e) => e.failure, 'failure', failure));

  setUp(() async {
    now = DateTime.utc(2026, 11, 17, 12);
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  Future<String> bank(String name, String last4, {String bankName = 'Federal Bank', bool makeDefault = false}) {
    // Each account a moment later, so "oldest" is well defined.
    now = now.add(const Duration(seconds: 1));
    return ledger.addAccount(
      kind: AccountKind.bank,
      name: name,
      bankName: bankName,
      bankCode: 'FEDBNK',
      last4: last4,
      makeDefault: makeDefault,
    );
  }

  Future<List<LedgerAccount>> banks() => ledger.watchAccounts(AccountKind.bank).first;

  group('adding', () {
    test('keeps the bank name and the trimmed nickname; nothing is the default by itself', () async {
      await bank('  Primary ', '1111');
      await bank('Savings', '2222', bankName: 'HDFC Bank');
      final list = await banks();
      expect(list.map((a) => a.nickname), ['Primary', 'Savings']);
      expect(list.map((a) => a.bankName), ['Federal Bank', 'HDFC Bank']);
      expect(list.map((a) => a.isDefault), [false, false], reason: 'not even the first one');
    });

    test('a new default replaces the old one', () async {
      await bank('Primary', '1111', makeDefault: true);
      await bank('Salary', '3333', makeDefault: true);
      expect((await banks()).map((a) => a.isDefault), [false, true]);
    });

    test('needs a nickname, and three or four digits; a card needs four', () async {
      await expectLater(bank(' ', '1111'), fails(LedgerFailure.invalidAccount));
      for (final wrong in ['11', '11111']) {
        await expectLater(bank('Primary', wrong), fails(LedgerFailure.invalidAccount));
      }
      await expectLater(
        ledger.addAccount(kind: AccountKind.creditCard, name: 'Card', last4: '111'),
        fails(LedgerFailure.invalidAccount),
      );
      await bank('Salary', '864');
      expect((await banks()).single.last4, '864', reason: 'never filled in to four');
      await expectLater(bank('Primary', '11a1'), fails(LedgerFailure.invalidAccount));
      await expectLater(
        ledger.addAccount(kind: AccountKind.cash, name: 'Wallet'),
        fails(LedgerFailure.invalidAccount),
        reason: 'there is only one Cash in hand',
      );
    });

    test('one bank cannot have the same ending twice, in either order', () async {
      Future<String> at(String code, String digits) => ledger.addAccount(
        kind: AccountKind.bank,
        name: '$code $digits',
        bankName: code,
        bankCode: code,
        last4: digits,
      );
      await at('ICICIT', '7742');
      await expectLater(at('ICICIT', '742'), fails(LedgerFailure.duplicateAccount));
      await at('HDFCBK', '864');
      await expectLater(at('HDFCBK', '4864'), fails(LedgerFailure.duplicateAccount));
      // Two accounts with four digits are different, and so are two banks.
      await at('ICICIT', '3742');
      await at('ICICIT', '4864');
      final typed = await ledger.addAccount(kind: AccountKind.bank, name: 'Typed', bankName: 'Lake Bank', last4: '927');
      await expectLater(
        ledger.addAccount(kind: AccountKind.bank, name: 'Typed 2', bankName: ' lake bank', last4: '5927'),
        fails(LedgerFailure.duplicateAccount),
        reason: 'a bank typed by hand is known by its name',
      );
      // Removing one frees its ending.
      await ledger.removeAccount(typed);
      await ledger.addAccount(kind: AccountKind.bank, name: 'Typed 2', bankName: 'Lake Bank', last4: '5927');
    });

    test('a new bank is checked for the same ending too, and three digits can become four', () async {
      final salary = await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Salary',
        bankName: 'HDFC Bank',
        bankCode: 'HDFCBK',
        last4: '742',
      );
      await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Joint',
        bankName: 'ICICI Bank',
        bankCode: 'ICICIT',
        last4: '7742',
      );
      Future<void> save({({String name, String? code})? bank, String? last4}) =>
          ledger.saveAccountDetails(salary, nickname: 'Salary', isDefault: false, bank: bank, last4: last4);
      const icici = (name: 'ICICI Bank', code: 'ICICIT');
      await expectLater(save(bank: icici), fails(LedgerFailure.duplicateAccount));
      expect((await ledger.getAccount(salary))!.bankCode, 'HDFCBK', reason: 'nothing was saved');
      await save(bank: icici, last4: '3742');
      expect((await ledger.getAccount(salary))!.last4, '3742');
      await expectLater(save(last4: '742'), fails(LedgerFailure.duplicateAccount));
    });

    test('the same four digits cannot be saved twice for one kind, whatever the bank', () async {
      await bank('Primary', '1111');
      await expectLater(bank('Again', '1111', bankName: 'federal bank'), fails(LedgerFailure.duplicateAccount));
      await expectLater(bank('Other', '1111', bankName: 'HDFC Bank'), fails(LedgerFailure.duplicateAccount));
      // Bank accounts and cards are checked apart: a card may share them.
      await ledger.addAccount(kind: AccountKind.creditCard, name: 'Card', bankName: 'Federal Bank', last4: '1111');
      await expectLater(
        ledger.addAccount(kind: AccountKind.creditCard, name: 'Card 2', bankName: 'HDFC Bank', last4: '1111'),
        fails(LedgerFailure.duplicateAccount),
      );
      expect(await banks(), hasLength(1));
    });

    test('a removed account frees its digits', () async {
      final primary = await bank('Primary', '1111');
      await ledger.removeAccount(primary);
      await bank('Primary', '1111');
      expect(await banks(), hasLength(1));
    });
  });

  group('default and remove', () {
    test('removing the default leaves none until you choose one', () async {
      final primary = await bank('Primary', '1111', makeDefault: true);
      await bank('Savings', '2222');
      await bank('Salary', '3333');
      await ledger.removeAccount(primary);
      final list = await banks();
      expect(list.map((a) => a.nickname), ['Savings', 'Salary']);
      expect(list.map((a) => a.isDefault), [false, false]);
    });

    test('removing another account leaves the default alone', () async {
      await bank('Primary', '1111', makeDefault: true);
      final savings = await bank('Savings', '2222');
      await ledger.removeAccount(savings);
      expect((await banks()).single.isDefault, isTrue);
    });

    test('a removed account cannot become the default', () async {
      await bank('Primary', '1111');
      final savings = await bank('Savings', '2222');
      await ledger.removeAccount(savings);
      await expectLater(ledger.setDefault(savings), fails(LedgerFailure.accountRemoved));
    });

    test('the list follows changes as they happen', () async {
      final updates = ledger.watchAccounts(AccountKind.bank).map((list) => list.length);
      final seen = <int>[];
      final subscription = updates.listen(seen.add);
      await pumpEventQueue();
      final primary = await bank('Primary', '1111');
      await pumpEventQueue();
      await ledger.removeAccount(primary);
      await pumpEventQueue();
      await subscription.cancel();
      expect(seen, [0, 1, 0]);
    });
  });

  group('spending this month', () {
    test('counts each funding account, net of refunds, in the purchase month only', () async {
      final primary = await bank('Primary', '1111');
      final kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', last4: '4444');
      Future<String> spend(int paise, String from, PaymentMethod method, DateTime at) => ledger.recordExpense(
        amountPaise: paise,
        method: method,
        fundingAccountId: from,
        categoryId: food,
        occurredAt: at,
      );
      final nov = DateTime(2026, 11, 10, 12);
      await spend(25000, primary, PaymentMethod.upi, nov);
      await spend(12000, primary, PaymentMethod.upi, DateTime(2026, 10, 31, 12)); // October
      final shoes = await spend(99900, kiwi, PaymentMethod.creditCard, nov);
      await spend(4000, cash, PaymentMethod.cash, nov);
      final deleted = await spend(5000, cash, PaymentMethod.cash, nov);
      await ledger.delete(deleted);
      // Refunded in December, it still lowers November (purchase month).
      await ledger.recordRefund(
        originalId: shoes,
        amountPaise: 30000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: DateTime(2026, 12, 2, 12),
      );
      // A transfer into cash is not spending.
      await ledger.recordTransfer(amountPaise: 200000, fromAccountId: primary, toAccountId: cash, occurredAt: nov);

      expect(await ledger.watchMonthSpending(DateTime(2026, 11)).first, {primary: 25000, kiwi: 69900, cash: 4000});
      expect(await ledger.watchMonthSpending(DateTime(2026, 10)).first, {primary: 12000});
      expect(await ledger.watchMonthSpending(DateTime(2026, 12)).first, isEmpty);
    });

    test('December rolls over into January', () async {
      final primary = await bank('Primary', '1111');
      await ledger.recordExpense(
        amountPaise: 100,
        method: PaymentMethod.upi,
        fundingAccountId: primary,
        categoryId: food,
        occurredAt: DateTime(2026, 12, 31, 20),
      );
      expect(await ledger.watchMonthSpending(DateTime(2026, 12)).first, {primary: 100});
      expect(await ledger.watchMonthSpending(DateTime(2027)).first, isEmpty);
    });
  });

  group('Cash in hand', () {
    test('starts at ₹0, not counted', () async {
      final summary = await ledger.watchCashInHand().first;
      expect(summary.balance.paise, 0);
      expect(summary.lastCountAt, isNull);
      expect(summary.lastInAt, isNull);
    });

    test('follows each count as it is saved', () async {
      final seen = <int>[];
      final subscription = ledger.watchCashInHand().listen((summary) => seen.add(summary.balance.paise));
      await pumpEventQueue();
      await ledger.countCash(35000);
      await pumpEventQueue();
      now = now.add(const Duration(minutes: 1));
      await ledger.countCash(20000);
      await pumpEventQueue();
      await subscription.cancel();
      expect(seen, [0, 35000, 20000]);
    });

    test('shows the count, then the latest ATM withdrawal', () async {
      final primary = await bank('Primary', '1111');
      await ledger.countCash(35000);
      var summary = await ledger.watchCashInHand().first;
      expect(summary.balance.paise, 35000);
      expect(summary.lastCountAt, now);

      final atm = now.add(const Duration(hours: 2));
      await ledger.recordTransfer(amountPaise: 200000, fromAccountId: primary, toAccountId: cash, occurredAt: atm);
      summary = await ledger.watchCashInHand().first;
      expect(summary.balance.paise, 235000);
      expect(summary.lastInPaise, 200000);
      expect(summary.lastInAt, atm);
    });
  });

  group('card bill due date (part 8b)', () {
    LedgerAccount cardDue(int? day) =>
        LedgerAccount(id: 'c', kind: AccountKind.creditCard, nickname: 'Kiwi', isDefault: false, billDueDay: day);

    test('the next due date is this month, today included, or next month', () {
      final mid = DateTime(2026, 11, 15, 10);
      expect(cardDue(null).nextBillDue(mid), isNull);
      expect(cardDue(20).nextBillDue(mid), DateTime(2026, 11, 20));
      expect(cardDue(15).nextBillDue(mid), DateTime(2026, 11, 15), reason: 'due today is still due');
      expect(cardDue(5).nextBillDue(mid), DateTime(2026, 12, 5));
    });

    test('a shorter month uses its last day, and December rolls into January', () {
      expect(cardDue(31).nextBillDue(DateTime(2026, 11, 15)), DateTime(2026, 11, 30));
      expect(cardDue(31).nextBillDue(DateTime(2027, 2, 10)), DateTime(2027, 2, 28));
      expect(cardDue(30).nextBillDue(DateTime(2028, 2, 29)), DateTime(2028, 2, 29), reason: 'a leap year');
      expect(cardDue(5).nextBillDue(DateTime(2026, 12, 20)), DateTime(2027, 1, 5));
    });

    test('Account details change the bank and digits; digits stay unique within a kind', () async {
      final primary = await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Primary',
        bankName: 'Federal Bank',
        bankCode: 'FEDBNK',
        last4: '2210',
      );
      await bank('Savings', '8124');
      final card = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', last4: '4417');

      await ledger.saveAccountDetails(
        primary,
        nickname: 'Primary',
        isDefault: false,
        bank: (name: ' Indian Bank ', code: 'INDBNK'),
        last4: '3301',
      );
      var saved = (await ledger.getAccount(primary))!;
      expect((saved.bankName, saved.bankCode, saved.last4), ('Indian Bank', 'INDBNK', '3301'));

      await ledger.saveAccountDetails(primary, nickname: 'Main', isDefault: false);
      saved = (await ledger.getAccount(primary))!;
      expect((saved.nickname, saved.bankName, saved.bankCode, saved.last4), ('Main', 'Indian Bank', 'INDBNK', '3301'));

      await ledger.saveAccountDetails(
        primary,
        nickname: 'Main',
        isDefault: false,
        bank: (name: 'My Local Bank', code: null),
      );
      saved = (await ledger.getAccount(primary))!;
      expect((saved.bankName, saved.bankCode), ('My Local Bank', null), reason: 'a typed bank has no SMS code');

      await ledger.saveAccountDetails(primary, nickname: 'Main', isDefault: false, last4: '3301');
      await expectLater(
        ledger.saveAccountDetails(primary, nickname: 'Main', isDefault: false, last4: '8124'),
        fails(LedgerFailure.duplicateAccount),
      );
      await ledger.saveAccountDetails(card, nickname: 'Kiwi', isDefault: false, last4: '8124');
      expect((await ledger.getAccount(card))!.last4, '8124', reason: 'a card and a bank account may share digits');
      for (final wrong in ['12', '12a4', '12345']) {
        await expectLater(
          ledger.saveAccountDetails(primary, nickname: 'Main', isDefault: false, last4: wrong),
          fails(LedgerFailure.invalidAccount),
        );
      }
      await expectLater(
        ledger.saveAccountDetails(primary, nickname: 'Main', isDefault: false, bank: (name: '  ', code: null)),
        fails(LedgerFailure.invalidAccount),
      );
      expect((await ledger.getAccount(primary))!.last4, '3301');
    });

    test('Account details save the nickname, default and due day; only a card has one, from 1 to 31', () async {
      final kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', last4: '4417', billDueDay: 5);
      final other = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Other',
        last4: '7781',
        makeDefault: true,
      );
      expect((await ledger.getAccount(kiwi))!.billDueDay, 5);

      await ledger.saveAccountDetails(kiwi, nickname: '  My Kiwi ', isDefault: true, billDueDay: 31);
      final saved = (await ledger.getAccount(kiwi))!;
      expect((saved.nickname, saved.isDefault, saved.billDueDay, saved.last4), ('My Kiwi', true, 31, '4417'));
      expect((await ledger.getAccount(other))!.isDefault, isFalse, reason: 'one default of each kind');

      await ledger.saveAccountDetails(kiwi, nickname: 'My Kiwi', isDefault: false);
      final cleared = (await ledger.getAccount(kiwi))!;
      expect((cleared.isDefault, cleared.billDueDay), (false, null));

      await expectLater(
        ledger.saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false, billDueDay: 0),
        fails(LedgerFailure.invalidAccount),
      );
      await expectLater(
        ledger.saveAccountDetails(kiwi, nickname: 'Kiwi', isDefault: false, billDueDay: 32),
        fails(LedgerFailure.invalidAccount),
      );
      await expectLater(
        ledger.saveAccountDetails(kiwi, nickname: '   ', isDefault: false),
        fails(LedgerFailure.invalidAccount),
      );
      final primary = await bank('Primary', '2210');
      await expectLater(
        ledger.saveAccountDetails(primary, nickname: 'Primary', isDefault: false, billDueDay: 5),
        fails(LedgerFailure.invalidAccount),
      );
      await expectLater(
        ledger.addAccount(kind: AccountKind.bank, name: 'Savings', last4: '8124', billDueDay: 5),
        fails(LedgerFailure.invalidAccount),
      );
    });

    test('An alert email is optional, saved in lower case, shared, changed and cleared (Phase 6)', () async {
      final card = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Kiwi',
        last4: '4417',
        alertEmail: '  Asha.K@Example.com ',
      );
      final primary = await bank('Primary', '2210');
      expect((await ledger.getAccount(card))!.alertEmail, 'asha.k@example.com');
      expect((await ledger.getAccount(primary))!.alertEmail, isNull);

      await ledger.saveAccountDetails(
        primary,
        nickname: 'Primary',
        isDefault: false,
        alertEmail: (address: 'asha.k@example.com'),
      );
      expect(
        (await ledger.getAccount(primary))!.alertEmail,
        'asha.k@example.com',
        reason: 'two accounts may share one',
      );

      await ledger.saveAccountDetails(primary, nickname: 'Main', isDefault: false);
      expect((await ledger.getAccount(primary))!.alertEmail, 'asha.k@example.com', reason: 'left out, it stays');

      await ledger.saveAccountDetails(primary, nickname: 'Main', isDefault: false, alertEmail: (address: null));
      expect((await ledger.getAccount(primary))!.alertEmail, isNull);
      expect((await ledger.accounts(AccountKind.creditCard)).single.alertEmail, 'asha.k@example.com');

      for (final wrong in ['asha', 'asha@', '@example.com', 'asha@example', 'a b@example.com', 'asha@@example.com']) {
        await expectLater(
          ledger.addAccount(kind: AccountKind.bank, name: 'Salary', alertEmail: wrong),
          fails(LedgerFailure.invalidAccount),
          reason: wrong,
        );
        await expectLater(
          ledger.saveAccountDetails(primary, nickname: 'Main', isDefault: false, alertEmail: (address: wrong)),
          fails(LedgerFailure.invalidAccount),
          reason: wrong,
        );
      }
    });
  });
}
