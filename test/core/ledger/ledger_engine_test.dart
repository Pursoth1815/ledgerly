import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

import '../../support/fill_categories.dart';

/// The money rules from proposal section 4 and ADR 0006, one test each.
/// Amounts are in paise: ₹62 is 6200.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late String primary; // a bank account used for UPI
  late String savings;
  late String kiwi; // a credit card
  const food = 'category-food';
  const shopping = 'category-shopping';
  const travel = 'category-travel';
  const cash = SystemAccounts.cash;
  final nov = DateTime.utc(2026, 11, 10, 6);

  Matcher fails(LedgerFailure failure) => throwsA(isA<LedgerException>().having((e) => e.failure, 'failure', failure));
  Future<int> balance(String id) async => (await ledger.balanceOf(id)).paise;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => DateTime.utc(2026, 11, 17, 12));
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '1111');
    savings = await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '2222');
    kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '3333');
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty, reason: 'every test must leave the ledger healthy');
    await db.close();
  });

  Future<String> spend(
    int paise, {
    String from = '',
    PaymentMethod method = PaymentMethod.upi,
    String category = food,
  }) => ledger.recordExpense(
    amountPaise: paise,
    method: method,
    fundingAccountId: from.isEmpty ? primary : from,
    categoryId: category,
    occurredAt: nov,
  );

  List<String> names(List<LedgerCategory> all) => [for (final k in all) k.name];

  group('set-up', () {
    test('every install has Cash in hand and the fourteen default categories, once', () async {
      await ledger.ensureDefaults();
      final categories = await db.select(db.categories).get();
      expect(categories, hasLength(14));
      final names = await (db.select(db.accounts)..where((a) => a.kind.equals('category'))).map((a) => a.name).get();
      expect(
        names,
        containsAll([
          'Food',
          'Snacks',
          'Groceries',
          'Travel',
          'Shopping',
          'Bills',
          'Health',
          'Fuel',
          'Movies',
          'Rent',
          'Subscriptions',
          'Insurance',
          'Investments',
          'Misc',
        ]),
      );
      expect((await (db.select(db.accounts)..where((a) => a.id.equals(cash))).getSingle()).name, 'Cash in hand');
    });

    test('Gifts is not a default, and goes from an install that never used it', () async {
      expect(names(await ledger.categories()), isNot(contains('Gifts')));
      Future<String> oldGifts() async {
        await db
            .into(db.accounts)
            .insert(AccountsCompanion.insert(id: 'category-gifts', kind: 'category', name: 'Gifts', createdAt: 1));
        await db
            .into(db.categories)
            .insert(CategoriesCompanion.insert(accountId: 'category-gifts', colour: 9, icon: 'gift', sortOrder: 11));
        return 'category-gifts';
      }

      await oldGifts();
      await ledger.ensureDefaults();
      expect(names(await ledger.categories()), isNot(contains('Gifts')));
      // Its colour and icon are free again, for one the owner adds.
      final mine = await ledger.addCategory(name: 'Gifts', colour: 9, icon: 'gift');
      expect((await ledger.categories()).reversed.skip(1).first.id, mine);
    });

    test('a Gifts that was used stays, as a category the owner can delete', () async {
      await db
          .into(db.accounts)
          .insert(AccountsCompanion.insert(id: 'category-gifts', kind: 'category', name: 'Gifts', createdAt: 1));
      await db
          .into(db.categories)
          .insert(CategoriesCompanion.insert(accountId: 'category-gifts', colour: 9, icon: 'gift', sortOrder: 11));
      final bought = await spend(4500, category: 'category-gifts');
      await ledger.ensureDefaults();
      final gifts = (await ledger.categories()).singleWhere((k) => k.name == 'Gifts');
      expect(gifts.builtIn, isFalse);
      await ledger.deleteCategories([gifts.id]);
      expect((await ledger.getExpense(bought))!.categoryId, miscCategoryId);
    });

    test('nothing is a default until chosen; one default per kind', () async {
      final accounts = {for (final a in await db.select(db.accounts).get()) a.id: a};
      expect([primary, savings, kiwi].map((id) => accounts[id]!.isDefault), [false, false, false]);
      await ledger.setDefault(primary);
      await ledger.setDefault(kiwi);
      await ledger.setDefault(savings);
      final after = {for (final a in await db.select(db.accounts).get()) a.id: a};
      expect(after[primary]!.isDefault, isFalse);
      expect(after[savings]!.isDefault, isTrue);
      expect(after[kiwi]!.isDefault, isTrue, reason: 'the card default is separate');
    });

    test('a removed account keeps its past transactions but takes no new ones', () async {
      await spend(6200, from: savings);
      await ledger.removeAccount(savings);
      expect(await balance(savings), -6200);
      expect(() => spend(100, from: savings), fails(LedgerFailure.accountRemoved));
    });

    test('Cash in hand and the bookkeeping accounts cannot be removed', () async {
      expect(() => ledger.removeAccount(cash), fails(LedgerFailure.systemAccount));
    });
  });

  group('spending', () {
    test('₹62 by UPI: Snacks +6200, Primary −6200', () async {
      await spend(6200);
      expect(await balance(food), 6200);
      expect(await balance(primary), -6200);
    });

    test('a card paid by UPI QR is a Credit Card expense', () async {
      final id = await ledger.recordExpense(
        amountPaise: 70500,
        method: PaymentMethod.creditCard,
        channel: 'upi_qr',
        fundingAccountId: kiwi,
        categoryId: travel,
        occurredAt: nov,
      );
      expect(await balance(kiwi), -70500, reason: 'owed on the card');
      final row = await (db.select(db.ledgerTransactions)..where((t) => t.id.equals(id))).getSingle();
      expect((row.paymentMethod, row.channel), ('credit_card', 'upi_qr'));
    });

    test('a cash expense lowers Cash in hand', () async {
      await spend(4000, from: cash, method: PaymentMethod.cash);
      expect(await balance(cash), -4000);
    });

    test('the method must fit: UPI cannot be paid from a card', () async {
      expect(() => spend(100, from: kiwi), fails(LedgerFailure.methodMismatch));
    });

    test('amounts must be positive', () async {
      expect(() => spend(0), fails(LedgerFailure.invalidAmount));
      expect(() => spend(-5), fails(LedgerFailure.invalidAmount));
    });
  });

  group('not spending', () {
    test('paying the card bill is a settlement, not spending', () async {
      await spend(129900, from: kiwi, method: PaymentMethod.creditCard, category: shopping);
      await ledger.recordCardPayment(amountPaise: 129900, fromBankId: savings, cardId: kiwi, occurredAt: nov);
      expect(await balance(kiwi), 0);
      expect(await balance(savings), -129900);
      expect(await balance(shopping), 129900, reason: 'spending counted once, at purchase');
    });

    test('an ATM withdrawal moves money to Cash in hand and is not spending', () async {
      await ledger.recordTransfer(amountPaise: 200000, fromAccountId: savings, toAccountId: cash, occurredAt: nov);
      expect(await balance(cash), 200000);
      expect(await balance(savings), -200000);
      for (final category in [food, shopping, travel]) {
        expect(await balance(category), 0);
      }
    });

    test('salary is income against the bank account, never spending', () async {
      await ledger.recordIncome(amountPaise: 6000000, toAccountId: savings, occurredAt: nov, source: 'Salary');
      expect(await balance(savings), 6000000);
      expect(await balance(SystemAccounts.income), -6000000);
    });

    test('a transfer to the same account is refused', () async {
      expect(
        () => ledger.recordTransfer(amountPaise: 100, fromAccountId: savings, toAccountId: savings, occurredAt: nov),
        fails(LedgerFailure.wrongShape),
      );
    });
  });

  group('refunds', () {
    test('a refund reduces the original category', () async {
      final order = await spend(129900, from: kiwi, method: PaymentMethod.creditCard, category: shopping);
      await ledger.recordRefund(
        originalId: order,
        amountPaise: 30000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: nov,
      );
      expect(await balance(shopping), 99900);
      expect(await balance(kiwi), -99900);
    });

    test('refunded to a bank: spending falls, but the card still owes', () async {
      final order = await spend(129900, from: kiwi, method: PaymentMethod.creditCard, category: shopping);
      await ledger.recordRefund(
        originalId: order,
        amountPaise: 129900,
        method: PaymentMethod.upi,
        destinationAccountId: savings,
        occurredAt: nov,
      );
      expect(await balance(shopping), 0);
      expect(await balance(savings), 129900);
      expect(await balance(kiwi), -129900, reason: 'the card bill is still owed');
    });

    test('refunds can never add up to more than the original', () async {
      final order = await spend(10000);
      await ledger.recordRefund(
        originalId: order,
        amountPaise: 6000,
        method: PaymentMethod.upi,
        destinationAccountId: primary,
        occurredAt: nov,
      );
      expect(
        () => ledger.recordRefund(
          originalId: order,
          amountPaise: 4001,
          method: PaymentMethod.upi,
          destinationAccountId: primary,
          occurredAt: nov,
        ),
        fails(LedgerFailure.refundExceedsOriginal),
      );
    });

    test('an edit cannot lower a purchase below what was refunded', () async {
      final order = await spend(10000);
      await ledger.recordRefund(
        originalId: order,
        amountPaise: 6000,
        method: PaymentMethod.upi,
        destinationAccountId: primary,
        occurredAt: nov,
      );
      expect(
        () => ledger.editExpense(
          order,
          amountPaise: 5000,
          method: PaymentMethod.upi,
          fundingAccountId: primary,
          categoryId: food,
          occurredAt: nov,
        ),
        fails(LedgerFailure.refundExceedsOriginal),
      );
    });

    test('a refund needs a live original purchase', () async {
      final order = await spend(10000);
      await ledger.delete(order);
      expect(
        () => ledger.recordRefund(
          originalId: order,
          amountPaise: 100,
          method: PaymentMethod.upi,
          destinationAccountId: primary,
          occurredAt: nov,
        ),
        fails(LedgerFailure.refundWithoutOriginal),
      );
    });
  });

  group('edits, deletes and undo', () {
    test('an edit keeps the id, replaces the postings and adds a revision', () async {
      final id = await spend(6200);
      await ledger.editExpense(
        id,
        amountPaise: 8000,
        method: PaymentMethod.creditCard,
        fundingAccountId: kiwi,
        categoryId: travel,
        occurredAt: nov,
      );
      expect(await balance(primary), 0);
      expect(await balance(kiwi), -8000);
      expect(await balance(food), 0);
      expect(await balance(travel), 8000);
      final revisions = await (db.select(db.transactionRevisions)..where((r) => r.transactionId.equals(id))).get();
      expect(revisions.map((r) => r.action), ['create', 'edit']);
    });

    test('undo restores the previous version, as a new revision', () async {
      final id = await spend(6200);
      await ledger.editExpense(
        id,
        amountPaise: 8000,
        method: PaymentMethod.upi,
        fundingAccountId: primary,
        categoryId: travel,
        occurredAt: nov,
      );
      await ledger.undo(id, expectedRevision: 2);
      expect(await balance(food), 6200);
      expect(await balance(travel), 0);
      final row = await (db.select(db.ledgerTransactions)..where((t) => t.id.equals(id))).getSingle();
      expect(row.revision, 3);
    });

    test('undo is refused when something changed since', () async {
      final id = await spend(6200);
      await ledger.editExpense(
        id,
        amountPaise: 8000,
        method: PaymentMethod.upi,
        fundingAccountId: primary,
        categoryId: food,
        occurredAt: nov,
      );
      expect(() => ledger.undo(id, expectedRevision: 1), fails(LedgerFailure.changedSince));
    });

    test('a delete is soft and can be undone', () async {
      final id = await spend(6200);
      await ledger.delete(id);
      expect(await balance(food), 0);
      expect(await (db.select(db.ledgerTransactions)..where((t) => t.id.equals(id))).getSingleOrNull(), isNotNull);
      await ledger.undo(id, expectedRevision: 2);
      expect(await balance(food), 6200);
    });

    test('undoing a new expense removes it again', () async {
      final id = await spend(6200);
      await ledger.undo(id, expectedRevision: 1);
      expect(await balance(food), 0);
    });

    test('a purchase with refunds is deleted only together with them', () async {
      final order = await spend(10000);
      await ledger.recordRefund(
        originalId: order,
        amountPaise: 4000,
        method: PaymentMethod.upi,
        destinationAccountId: primary,
        occurredAt: nov,
      );
      expect(() => ledger.delete(order), fails(LedgerFailure.hasLiveRefunds));
      await ledger.delete(order, withRefunds: true);
      expect(await balance(food), 0);
      expect(await balance(primary), 0);
    });
  });

  group('reads for the expense form', () {
    test('categories come in their sheet order, and follow changes', () async {
      final first = await ledger.watchCategories().first;
      expect(first.map((k) => k.name).take(3), ['Food', 'Snacks', 'Groceries']);
      expect(first, hasLength(14));
      expect(first.first.colour, 0);
      final mine = await ledger.addCategory(name: 'Pets', colour: 11, icon: 'paw');
      final later = await ledger.watchCategories().first;
      expect(later.map((k) => k.id).skip(later.length - 2), [mine, miscCategoryId], reason: 'last, before Misc');
    });

    test('an expense loads back as it was saved, with its revision', () async {
      final id = await ledger.recordExpense(
        amountPaise: 25000,
        method: PaymentMethod.creditCard,
        fundingAccountId: kiwi,
        categoryId: shopping,
        occurredAt: nov,
        merchant: 'Amazon',
        note: 'Charger',
        channel: 'upi_qr',
      );
      final expense = (await ledger.getExpense(id))!;
      expect(expense.amountPaise, 25000);
      expect(expense.method, PaymentMethod.creditCard);
      expect(expense.channel, 'upi_qr');
      expect(expense.fundingAccountId, kiwi);
      expect(expense.categoryId, shopping);
      expect(expense.occurredAt, nov.toLocal());
      expect((expense.merchant, expense.note), ('Amazon', 'Charger'));
      expect(expense.revision, 1);
    });

    test('a deleted expense, or anything that is not an expense, does not load', () async {
      final id = await spend(6200);
      await ledger.delete(id);
      expect(await ledger.getExpense(id), isNull);
      final atm = await ledger.recordTransfer(
        amountPaise: 100000,
        fromAccountId: primary,
        toAccountId: cash,
        occurredAt: nov,
      );
      expect(await ledger.getExpense(atm), isNull);
      expect(await ledger.getExpense('missing'), isNull);
    });

    test('a removed account still loads, for an expense that used it', () async {
      await ledger.removeAccount(savings);
      final account = (await ledger.getAccount(savings))!;
      expect(account.nickname, 'Savings');
      expect(account.kind, AccountKind.bank);
    });
  });

  group('spending report (Money tab)', () {
    final from = DateTime(2026, 11);
    final to = DateTime(2026, 12);
    Future<SpendingReport> report() => ledger.watchSpending(from, to).first;
    Future<String> buy(
      int paise, {
      required String from,
      required PaymentMethod method,
      String category = food,
      DateTime? at,
      String? channel,
      String? merchant,
    }) => ledger.recordExpense(
      amountPaise: paise,
      method: method,
      fundingAccountId: from,
      categoryId: category,
      occurredAt: at ?? nov,
      channel: channel,
      merchant: merchant,
    );

    test('purchases in the period count net of their refunds, whenever they came', () async {
      final shoes = await buy(
        250000,
        from: kiwi,
        method: PaymentMethod.creditCard,
        category: shopping,
        merchant: 'Shoes',
      );
      await buy(32000, from: primary, method: PaymentMethod.upi);
      await ledger.recordRefund(
        originalId: shoes,
        amountPaise: 50000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: DateTime.utc(2026, 12, 3, 6), // in December
      );
      final r = await report();
      expect(r.totalPaise, 232000, reason: '2,500 − 500 refunded + 320');
      expect(r.entries, hasLength(2), reason: "December's refund is listed in December");
      expect(r.entries.firstWhere((e) => e.id == shoes).refundedPaise, 50000);
    });

    test('a refund of an October purchase is listed in November but counts in October', () async {
      final october = await buy(
        249900,
        from: kiwi,
        method: PaymentMethod.creditCard,
        category: shopping,
        at: DateTime.utc(2026, 10, 28, 6),
      );
      await ledger.recordRefund(
        originalId: october,
        amountPaise: 249900,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: DateTime.utc(2026, 11, 14, 6),
      );
      final r = await report();
      final refund = r.entries.single;
      expect(
        (refund.isRefund, refund.amountPaise, refund.originalDate, refund.accountId),
        (true, 249900, '2026-10-28', kiwi),
      );
      expect(r.totalPaise, 0);
      expect(r.byCategory, isEmpty);
      final oct = await ledger.watchSpending(DateTime(2026, 10), from).first;
      expect(oct.totalPaise, 0, reason: 'the purchase and its refund cancel in October');
    });

    test('totals by method, account and category; a method with nothing is left out', () async {
      await buy(32000, from: primary, method: PaymentMethod.upi);
      await buy(118000, from: kiwi, method: PaymentMethod.creditCard, channel: 'upi_qr');
      await buy(250000, from: kiwi, method: PaymentMethod.creditCard, category: shopping);
      final gone = await buy(9900, from: savings, method: PaymentMethod.upi);
      await ledger.delete(gone);
      final r = await report();
      expect(r.byMethod, [(PaymentMethod.upi, 32000), (PaymentMethod.creditCard, 368000)], reason: 'no Cash');
      expect(r.byAccount, {primary: 32000, kiwi: 368000});
      expect(r.byCategory, [(shopping, 250000), (food, 150000)]);
      expect(r.entries.map((e) => e.channel), contains('upi_qr'));
      final onlyKiwi = r.only(kiwi);
      expect((onlyKiwi.totalPaise, onlyKiwi.entries.length), (368000, 2));
      expect(r.entries.first.accountName, isNotEmpty);
    });

    test('a removed account keeps its name in the report', () async {
      await buy(20000, from: savings, method: PaymentMethod.upi);
      await ledger.removeAccount(savings);
      final r = await report();
      expect((r.entries.single.accountName, r.totalPaise), ('Savings', 20000));
    });
  });

  group('categories', () {
    test('a new category goes last, just before Misc, with its colour and icon', () async {
      final id = await ledger.addCategory(name: '  Coffee   beans ', colour: 11, icon: 'phone');
      final all = await ledger.watchCategories().first;
      expect(all.last.id, miscCategoryId, reason: 'Misc always last');
      final coffee = all[all.length - 2];
      expect(coffee.id, id);
      expect((coffee.name, coffee.colour, coffee.icon), ('Coffee beans', 11, 'phone'));
    });

    test('names are needed, short and unique, ignoring case', () async {
      await expectLater(ledger.addCategory(name: ' ', colour: 11, icon: 'paw'), fails(LedgerFailure.invalidCategory));
      await expectLater(
        ledger.addCategory(name: 'A' * (LedgerEngine.categoryNameMax + 1), colour: 11, icon: 'paw'),
        fails(LedgerFailure.invalidCategory),
      );
      await expectLater(
        ledger.addCategory(name: 'Pets', colour: LedgerEngine.categoryColours, icon: 'paw'),
        fails(LedgerFailure.invalidCategory),
      );
      await expectLater(
        ledger.addCategory(name: 'food', colour: 11, icon: 'paw'),
        fails(LedgerFailure.duplicateCategory),
      );
    });

    test('no two categories share a colour or an icon', () async {
      final defaults = await ledger.watchCategories().first;
      expect(defaults.map((k) => k.colour).toSet(), hasLength(14), reason: 'the defaults all differ');
      expect(defaults.map((k) => k.icon).toSet(), hasLength(14));
      await expectLater(
        ledger.addCategory(name: 'Pets', colour: 0, icon: 'paw'),
        fails(LedgerFailure.categoryLookTaken),
        reason: "Food's colour",
      );
      await expectLater(
        ledger.addCategory(name: 'Pets', colour: 11, icon: 'food'),
        fails(LedgerFailure.categoryLookTaken),
        reason: "Food's icon",
      );
      await expectLater(ledger.updateCategory(food, colour: 1), fails(LedgerFailure.categoryLookTaken));
      await ledger.updateCategory(food, colour: 0, icon: 'food'); // its own
    });

    test('the table refuses a shared colour even past the engine', () async {
      final pets = await ledger.addCategory(name: 'Pets', colour: 11, icon: 'paw');
      await expectLater(
        (db.update(
          db.categories,
        )..where((c) => c.accountId.equals(pets))).write(const CategoriesCompanion(colour: Value(0))),
        throwsA(isA<SqliteException>()),
      );
    });

    test('there can be twenty-five, one for each colour and icon', () async {
      await fillCategories(ledger);
      expect(await ledger.watchCategories().first, hasLength(LedgerEngine.categoryMax));
      await expectLater(
        ledger.addCategory(name: 'One more', colour: 11, icon: 'book'),
        fails(LedgerFailure.categoryLimit),
      );
    });

    test('Misc joins an install from before it, after the categories already there', () async {
      final pets = await ledger.addCategory(name: 'Pets', colour: 11, icon: 'paw');
      // As a version 6 install was: no Misc yet.
      await (db.delete(db.categories)..where((c) => c.accountId.equals(miscCategoryId))).go();
      await (db.delete(db.accounts)..where((a) => a.id.equals(miscCategoryId))).go();
      await ledger.ensureDefaults();
      final all = await ledger.watchCategories().first;
      expect(all.map((k) => k.id).skip(13), [pets, miscCategoryId]);
      expect(all.last.builtIn, isTrue);
      expect(all.firstWhere((k) => k.id == pets).builtIn, isFalse);
    });

    test('deleting moves its expenses and refunds to Misc, and frees its name, colour and icon', () async {
      final coffee = await ledger.addCategory(name: 'Coffee', colour: 11, icon: 'phone');
      final latte = await spend(18000, category: coffee);
      await spend(9000, category: coffee);
      await ledger.recordRefund(
        originalId: latte,
        amountPaise: 3000,
        method: PaymentMethod.upi,
        destinationAccountId: primary,
        occurredAt: nov.add(const Duration(hours: 2)),
      );
      final gone = await spend(500, category: coffee);
      await ledger.delete(gone);
      expect(await ledger.countCategoryExpenses([coffee]), 2, reason: 'live expenses only');

      await ledger.deleteCategories([coffee]);
      expect((await ledger.watchCategories().first).map((k) => k.id), isNot(contains(coffee)));
      expect((await ledger.watchCategorySpending(nov).first)[miscCategoryId], 24000, reason: 'refund moved too');
      expect((await ledger.getExpense(latte))!.categoryId, miscCategoryId);
      final revisions = await (db.select(db.transactionRevisions)..where((r) => r.transactionId.equals(latte))).get();
      expect(revisions.last.action, 'edit', reason: 'each move is an edit');
      await ledger.addCategory(name: 'Coffee', colour: 11, icon: 'phone'); // free again
    });

    test('deleting several moves them to the one you choose', () async {
      final tea = await ledger.addCategory(name: 'Tea', colour: 11, icon: 'phone');
      final juice = await ledger.addCategory(name: 'Juice', colour: 13, icon: 'car');
      await spend(2000, category: tea);
      await spend(3000, category: juice);
      expect(await ledger.countCategoryExpenses([tea, juice]), 2);
      await ledger.deleteCategories([tea, juice], moveTo: food);
      expect((await ledger.watchCategorySpending(nov).first)[food], 5000);
      expect(await ledger.watchCategories().first, hasLength(14));
    });

    test('default categories cannot be deleted, nor can expenses move into one being deleted', () async {
      final tea = await ledger.addCategory(name: 'Tea', colour: 11, icon: 'phone');
      await expectLater(ledger.deleteCategories([food]), fails(LedgerFailure.builtInCategory));
      await expectLater(ledger.deleteCategories([miscCategoryId]), fails(LedgerFailure.builtInCategory));
      await expectLater(ledger.deleteCategories([tea], moveTo: tea), fails(LedgerFailure.builtInCategory));
      await expectLater(ledger.deleteCategories([tea], moveTo: primary), fails(LedgerFailure.notFound));
    });

    test('renaming keeps its expenses, and may keep its own name', () async {
      final tea = await ledger.addCategory(name: 'Tea', colour: 13, icon: 'car');
      await spend(6200, category: tea);
      await ledger.updateCategory(tea, name: 'Chai', colour: 11);
      await ledger.updateCategory(tea, name: 'CHAI', icon: 'phone');
      final chai = (await ledger.watchCategories().first).firstWhere((k) => k.id == tea);
      expect((chai.name, chai.colour, chai.icon), ('CHAI', 11, 'phone'));
      expect((await ledger.watchCategorySpending(nov).first)[tea], 6200);
      await expectLater(ledger.updateCategory(tea, name: 'Snacks'), fails(LedgerFailure.duplicateCategory));
    });

    test('a default keeps its name; only its colour and icon change', () async {
      await expectLater(ledger.updateCategory(food, name: 'Meals'), fails(LedgerFailure.builtInCategory));
      await ledger.updateCategory(food, name: ' Food ', colour: 11, icon: 'phone');
      final meals = (await ledger.watchCategories().first).firstWhere((k) => k.id == food);
      expect((meals.name, meals.colour, meals.icon), ('Food', 11, 'phone'));
    });

    group('an install from before Movies, Insurance and Investments', () {
      /// As the install was on 7 Dec 2026: Fun with the star, no Insurance
      /// or Investments.
      Future<void> asBefore({String funName = 'Fun'}) async {
        for (final id in ['category-insurance', 'category-investments']) {
          await (db.delete(db.categories)..where((c) => c.accountId.equals(id))).go();
          await (db.delete(db.accounts)..where((a) => a.id.equals(id))).go();
        }
        await (db.update(
          db.accounts,
        )..where((a) => a.id.equals('category-fun'))).write(AccountsCompanion(name: Value(funName)));
        await (db.update(
          db.categories,
        )..where((c) => c.accountId.equals('category-fun'))).write(const CategoriesCompanion(icon: Value('star')));
      }

      Future<LedgerCategory?> category(String id) async =>
          (await ledger.watchCategories().first).where((k) => k.id == id).firstOrNull;

      test('Fun becomes Movies with the film icon, and the two new ones join after the rest', () async {
        await asBefore();
        final pets = await ledger.addCategory(name: 'Pets', colour: 21, icon: 'paw');
        await ledger.ensureDefaults();
        final movies = (await category('category-fun'))!;
        expect((movies.name, movies.icon, movies.colour, movies.builtIn), ('Movies', 'film', 12, true));
        final all = await ledger.watchCategories().first;
        expect(all.map((k) => k.id).skip(11), [
          pets,
          'category-insurance',
          'category-investments',
          miscCategoryId,
        ], reason: 'after the rest, and Misc moves back to the end');
        final insurance = (await category('category-insurance'))!;
        expect((insurance.icon, insurance.builtIn), ('shield', true));
        expect(insurance.colour, 9, reason: 'its own colour was taken by Pets, so the first free one');
        expect((await category('category-investments'))!.colour, 17);
        await ledger.ensureDefaults();
        expect(await ledger.watchCategories().first, hasLength(all.length), reason: 'once');
      });

      test('a default renamed before gets its name back', () async {
        await asBefore(funName: 'Outings');
        await (db.update(
          db.accounts,
        )..where((a) => a.id.equals(food))).write(const AccountsCompanion(name: Value('Meals')));
        await ledger.ensureDefaults();
        expect((await category('category-fun'))!.name, 'Movies');
        expect((await category(food))!.name, 'Food');
      });

      test("a name or an icon the owner's own category has is left alone", () async {
        await asBefore();
        await ledger.addCategory(name: 'movies', colour: 9, icon: 'film');
        await ledger.addCategory(name: 'Insurance', colour: 11, icon: 'phone');
        await ledger.ensureDefaults();
        final fun = (await category('category-fun'))!;
        expect((fun.name, fun.icon), ('Fun', 'star'));
        expect(await category('category-insurance'), isNull, reason: 'they have one of that name');
        expect(await category('category-investments'), isNotNull);
      });

      test('with no colour left, a new default waits', () async {
        await asBefore();
        const colours = [9, 11, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23];
        const icons = [
          'gift',
          'phone',
          'car',
          'plane',
          'book',
          'cap',
          'paw',
          'dumbbell',
          'scissors',
          'wifi',
          'bolt',
          'shirt',
          'film',
        ];
        for (var i = 0; i < colours.length; i++) {
          await ledger.addCategory(name: 'Extra $i', colour: colours[i], icon: icons[i]);
        }
        await ledger.ensureDefaults();
        expect(await category('category-insurance'), isNull);
        expect(await category('category-investments'), isNull);
        expect((await category('category-fun'))!.icon, 'star', reason: 'film is taken');
      });
    });

    test("each category's spending this month counts refunds and leaves deleted ones out", () async {
      final shoes = await spend(250000, category: shopping);
      await spend(6200);
      final gone = await spend(1000);
      await ledger.delete(gone);
      await ledger.recordRefund(
        originalId: shoes,
        amountPaise: 50000,
        method: PaymentMethod.upi,
        destinationAccountId: primary,
        occurredAt: nov.add(const Duration(days: 30)),
      );
      await ledger.recordExpense(
        amountPaise: 9900,
        method: PaymentMethod.upi,
        fundingAccountId: primary,
        categoryId: travel,
        occurredAt: DateTime.utc(2026, 10, 30, 6),
      );
      final spent = await ledger.watchCategorySpending(nov).first;
      expect(spent, {shopping: 200000, food: 6200}, reason: 'October is left out; the refund counts in November');
    });
  });

  group('Cash in hand and balances', () {
    test('each Update count sets Cash in hand; a new count replaces the last', () async {
      expect(await balance(cash), 0, reason: 'Cash in hand starts at ₹0');
      await ledger.countCash(250000);
      expect(await balance(cash), 250000);
      // Spent after the count (the clock says 17 Nov, 12:00), so it lowers it.
      await ledger.recordExpense(
        amountPaise: 4000,
        method: PaymentMethod.cash,
        fundingAccountId: cash,
        categoryId: food,
        occurredAt: DateTime.utc(2026, 11, 17, 13),
      );
      expect(await balance(cash), 246000);
      await ledger.countCash(240000, at: DateTime.utc(2026, 11, 17, 14));
      expect(await balance(cash), 240000, reason: 'the new count replaces it');
      expect(await balance(food), 4000, reason: 'the ₹60 gap is not spending');
      expect(await balance(SystemAccounts.adjustment), 0, reason: 'a count writes no money row');
      await ledger.countCash(0, at: DateTime.utc(2026, 11, 17, 15));
      expect(await balance(cash), 0, reason: 'an empty wallet is a valid count');
    });

    test('what is dated before the count is already in it, even when recorded later', () async {
      await ledger.countCash(50000, at: DateTime.utc(2026, 11, 17, 12));
      // The ATM SMS is read after the count (the phone froze Loopd).
      await ledger.recordTransfer(
        amountPaise: 200000,
        fromAccountId: savings,
        toAccountId: cash,
        occurredAt: DateTime.utc(2026, 11, 17, 10),
      );
      expect(await balance(cash), 50000, reason: 'the counted cash already held it');
      expect(await balance(savings), -200000, reason: 'the bank side still moves');
      await ledger.recordTransfer(
        amountPaise: 100000,
        fromAccountId: savings,
        toAccountId: cash,
        occurredAt: DateTime.utc(2026, 11, 17, 18),
      );
      expect(await balance(cash), 150000, reason: 'a withdrawal after the count adds to it');
    });

    test('with an opening balance, older history does not count twice', () async {
      await spend(5000, from: savings);
      final asOf = DateTime.utc(2026, 11, 12);
      await ledger.setOpeningBalance(savings, 1000000, asOf: asOf);
      await ledger.recordExpense(
        amountPaise: 2000,
        method: PaymentMethod.upi,
        fundingAccountId: savings,
        categoryId: food,
        occurredAt: DateTime.utc(2026, 11, 13),
      );
      final b = await ledger.balanceOf(savings);
      expect(b.hasOpening, isTrue);
      expect(b.paise, 998000);
    });

    test('without an opening balance, the figure is only movement since tracking began', () async {
      await spend(5000, from: savings);
      final b = await ledger.balanceOf(savings);
      expect(b.hasOpening, isFalse);
      expect(b.paise, -5000);
    });

    test('anything dated before a checked balance marks the check for a recheck', () async {
      final check = await ledger.addCheckpoint(savings, 500000, asOf: DateTime.utc(2026, 11, 15));
      await ledger.recordExpense(
        amountPaise: 2000,
        method: PaymentMethod.upi,
        fundingAccountId: savings,
        categoryId: food,
        occurredAt: DateTime.utc(2026, 11, 14),
      );
      final row = await (db.select(db.balanceCheckpoints)..where((c) => c.id.equals(check))).getSingle();
      expect(row.needsRecheck, isTrue);
    });
  });

  test('the database itself refuses a zero posting, even without the engine', () async {
    await expectLater(
      db
          .into(db.postings)
          .insert(PostingsCompanion.insert(id: 'x', transactionId: 'missing', accountId: cash, amountPaise: 0)),
      throwsA(anything),
    );
  });

  group('refunds in the spend-only wallet (part 8)', () {
    test('a refund changes in place, and still never adds up to more than the purchase', () async {
      final shoes = await spend(250000, from: kiwi, method: PaymentMethod.creditCard, category: shopping);
      final first = await ledger.recordRefund(
        originalId: shoes,
        amountPaise: 100000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: nov,
      );
      await ledger.recordRefund(
        originalId: shoes,
        amountPaise: 50000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: nov,
      );
      expect(await ledger.refundedPaise(shoes), 150000);
      expect(await ledger.refundedPaise(shoes, excluding: first), 50000);
      await ledger.editRefund(
        first,
        amountPaise: 200000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: nov,
      );
      expect((await ledger.getRefund(first))!.amountPaise, 200000);
      await expectLater(
        ledger.editRefund(
          first,
          amountPaise: 200001,
          method: PaymentMethod.creditCard,
          destinationAccountId: kiwi,
          occurredAt: nov,
        ),
        fails(LedgerFailure.refundExceedsOriginal),
      );
      expect(await ledger.getRefund(shoes), isNull, reason: 'a purchase is not a refund');
    });

    test('a refund may return to the card its purchase used, even after the card is removed', () async {
      final shoes = await spend(250000, from: kiwi, method: PaymentMethod.creditCard, category: shopping);
      await ledger.removeAccount(kiwi);
      await ledger.recordRefund(
        originalId: shoes,
        amountPaise: 100000,
        method: PaymentMethod.creditCard,
        destinationAccountId: kiwi,
        occurredAt: nov,
      );
      expect(await ledger.refundedPaise(shoes), 100000);
    });

    test('a purchase deleted with its refunds comes back with them on undo', () async {
      final shoes = await spend(250000, from: kiwi, method: PaymentMethod.creditCard, category: shopping);
      for (final paise in [100000, 50000]) {
        await ledger.recordRefund(
          originalId: shoes,
          amountPaise: paise,
          method: PaymentMethod.creditCard,
          destinationAccountId: kiwi,
          occurredAt: nov,
        );
      }
      expect(await ledger.refundsOf(shoes), hasLength(2));
      final revision = (await ledger.getExpense(shoes))!.revision;

      await ledger.delete(shoes, withRefunds: true);
      expect(await ledger.getExpense(shoes), isNull);
      expect(await ledger.refundsOf(shoes), isEmpty);

      await ledger.undo(shoes, expectedRevision: revision + 1);
      expect((await ledger.getExpense(shoes))!.amountPaise, 250000);
      expect(await ledger.refundsOf(shoes), hasLength(2));
      expect(await ledger.refundedPaise(shoes), 150000);
    });
  });
}
