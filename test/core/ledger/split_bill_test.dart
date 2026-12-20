import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/ledger/lending_types.dart';

/// Split a bill (Phase 11, part 4, round 49): the owner's share is spending,
/// each friend's share is lent to them. Every name and amount is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late String primary;
  late String savings;
  late String kiwi; // a credit card
  final now = DateTime(2026, 12, 19, 12);

  Matcher fails(LedgerFailure failure) => throwsA(isA<LedgerException>().having((e) => e.failure, 'failure', failure));
  DateTime day(int d, [int hour = 21]) => DateTime(2026, 12, d, hour);

  setUp(() async {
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

  const food = 'category-food';
  List<BillShare> shares(Map<String, int> paise) => [
    for (final MapEntry(key: person, value: amount) in paise.entries) BillShare(person: person, amountPaise: amount),
  ];
  Future<String> split(
    int bill,
    Map<String, int> friends, {
    String? from,
    PaymentMethod method = PaymentMethod.upi,
    int on = 12,
    String? id,
  }) => ledger.recordSplit(
    billPaise: bill,
    method: method,
    fundingAccountId: from ?? primary,
    categoryId: food,
    occurredAt: day(on),
    merchant: 'Saravana Bhavan',
    shares: shares(friends),
    id: id,
  );
  Future<void> change(String id, int bill, Map<String, int> friends, {String? from, int on = 12}) => ledger.editSplit(
    id,
    billPaise: bill,
    method: PaymentMethod.upi,
    fundingAccountId: from ?? primary,
    categoryId: food,
    occurredAt: day(on),
    merchant: 'Saravana Bhavan',
    shares: shares(friends),
  );
  Future<SpendingReport> december() => ledger.spending(DateTime(2026, 12), DateTime(2027));
  Future<LendingPerson?> person(String name) async =>
      (await ledger.lending()).people.where((p) => p.name == name).firstOrNull;
  Future<String> received(String name, int paise, {int on = 15}) async => ledger.recordRepayment(
    personId: (await person(name))!.id,
    amountPaise: paise,
    toAccountId: savings,
    occurredAt: day(on),
  );

  test('the whole bill is spending until paid back; each friend’s share goes to Dues', () async {
    final id = await split(210000, {'Arun': 70000, 'Divya': 70000});
    final report = await december();
    expect(report.totalPaise, 210000, reason: 'the owner paid it all (owner, 20 Dec 2026)');
    expect(report.byCategory, [(food, 210000)]);
    expect((await ledger.watchCategorySpending(DateTime(2026, 12)).first)[food], 210000);
    final entry = report.entries.single;
    expect((entry.id, entry.amountPaise, entry.splitPaise, entry.billPaise), (id, 70000, 2 * 70000, 210000));
    expect((entry.splitBackPaise, entry.splitLeftPaise), (0, 2 * 70000));
    expect(report.paidPaise, 210000);

    final arun = (await person('Arun'))!;
    expect(arun.owedPaise, 70000);
    final lent = arun.entries.single;
    expect(
      (lent.kind, lent.splitOf, lent.about, lent.account?.nickname),
      (TransactionKind.loan, id, 'Saravana Bhavan', 'Primary'),
    );
    expect((await person('Divya'))!.owedPaise, 70000);
  });

  test('money paid back comes off the bill’s month; a write-off stays spending', () async {
    await split(210000, {'Arun': 70000, 'Divya': 70000});
    // Arun pays back in January, for the December bill.
    await ledger.recordRepayment(
      personId: (await person('Arun'))!.id,
      amountPaise: 70000,
      toAccountId: savings,
      occurredAt: DateTime(2027, 1, 3, 10),
    );
    var entry = (await december()).entries.single;
    expect((entry.countedPaise, entry.splitBackPaise, entry.splitLeftPaise), (2 * 70000, 70000, 70000));
    expect((await ledger.spending(DateTime(2027), DateTime(2027, 2))).totalPaise, 0, reason: 'January is untouched');

    await ledger.writeOff((await person('Divya'))!.id);
    entry = (await december()).entries.single;
    expect((entry.countedPaise, entry.splitBackPaise, entry.splitLeftPaise), (2 * 70000, 70000, 0));
  });

  test('a bill on a card counts whole on its bill, however much is paid back', () async {
    await split(360000, {'Arun': 120000, 'Divya': 130000}, from: kiwi, method: PaymentMethod.creditCard);
    expect(((await december()).only(kiwi).totalPaise, (await december()).only(kiwi).paidPaise), (360000, 360000));
    await received('Arun', 120000);
    final card = (await december()).only(kiwi);
    expect((card.totalPaise, card.paidPaise), (240000, 360000), reason: 'spending drops; the card’s bill does not');
    final divya = (await person('Divya'))!.entries.single;
    expect(divya.account?.nickname, 'Kiwi');
    // Lending on its own is never from a card.
    await expectLater(
      ledger.recordLoan(person: 'Arun', amountPaise: 70000, fromAccountId: kiwi, occurredAt: day(12)),
      fails(LedgerFailure.wrongShape),
    );
  });

  test('a share for someone the owner owes is taken off what they owe', () async {
    await ledger.recordBorrow(person: 'Arun', amountPaise: 400000, intoAccountId: savings, occurredAt: day(5));
    await split(210000, {'Arun': 70000, 'Divya': 70000});
    final arun = (await person('Arun'))!;
    expect((arun.youOwePaise, arun.owedPaise), (330000, 0));
    // Set against what the owner owed Arun, his share counts as paid back.
    final entry = (await december()).entries.single;
    expect((entry.countedPaise, entry.splitBackPaise, entry.splitLeftPaise), (2 * 70000, 70000, 70000));
  });

  test('the expense loads with its shares and what each friend paid back', () async {
    final id = await split(210000, {'Arun': 70000, 'Divya': 70000});
    await received('Divya', 70000);
    final expense = (await ledger.getExpense(id))!;
    expect((expense.amountPaise, expense.billPaise), (70000, 210000));
    expect(
      [for (final s in expense.shares) (s.person, s.amountPaise, s.paidBackPaise)],
      [('Arun', 70000, 0), ('Divya', 70000, 70000)],
    );
  });

  test('changing a split changes Dues: shares, a friend added and a friend taken out', () async {
    final id = await split(210000, {'Arun': 70000, 'Divya': 70000}, from: kiwi, method: PaymentMethod.creditCard);
    // Paid from Primary after all; Meena joins, Divya leaves, Arun pays more.
    await change(id, 210000, {'Arun': 110000, 'Meena': 30000});
    final expense = (await ledger.getExpense(id))!;
    expect((expense.amountPaise, expense.fundingAccountId), (70000, primary));
    expect([for (final s in expense.shares) (s.person, s.amountPaise)], [('Arun', 110000), ('Meena', 30000)]);
    expect((await person('Divya'))?.owedPaise ?? 0, 0);
    expect((await december()).only(kiwi).paidPaise, 0);
    // With every friend taken out it is a plain expense again.
    await change(id, 210000, {});
    expect((await ledger.getExpense(id))!.shares, isEmpty);
    expect((await december()).totalPaise, 210000);
  });

  test('a friend’s share never goes below what they paid back, and they stay while they have', () async {
    final id = await split(210000, {'Arun': 70000, 'Divya': 70000});
    await received('Divya', 50000);
    await expectLater(change(id, 210000, {'Arun': 70000, 'Divya': 40000}), fails(LedgerFailure.moreThanOwed));
    await expectLater(change(id, 210000, {'Arun': 70000}), fails(LedgerFailure.loanHasRepayments));
    await expectLater(ledger.delete(id), fails(LedgerFailure.loanHasRepayments));
    // Nothing changed.
    expect((await ledger.getExpense(id))!.shares.length, 2);
  });

  test('deleting the expense takes its shares out of Dues, and Undo brings them all back', () async {
    final id = await split(210000, {'Arun': 70000, 'Divya': 70000});
    await ledger.delete(id);
    expect((await december()).entries, isEmpty);
    expect((await ledger.lending()).owedPaise, 0);
    await ledger.undo(id, expectedRevision: 2);
    expect((await december()).totalPaise, 210000);
    expect((await ledger.lending()).owedPaise, 2 * 70000);
  });

  test('Undo after saving removes the whole split, and after a change puts it back as it was', () async {
    final first = await split(210000, {'Arun': 70000, 'Divya': 70000});
    await ledger.undo(first, expectedRevision: 1);
    expect((await december()).entries, isEmpty);
    expect((await ledger.lending()).owedPaise, 0);

    final id = await split(210000, {'Arun': 70000, 'Divya': 70000});
    await change(id, 210000, {'Arun': 110000, 'Meena': 30000});
    await ledger.undo(id, expectedRevision: 2);
    final back = (await ledger.getExpense(id))!;
    expect([for (final s in back.shares) (s.person, s.amountPaise)], [('Arun', 70000), ('Divya', 70000)]);
    expect((await person('Meena'))?.owedPaise ?? 0, 0);
  });

  test('a split needs a friend, each once and above ₹0, and leaves the owner a share', () async {
    await expectLater(split(210000, {}), fails(LedgerFailure.invalidSplit));
    await expectLater(split(210000, {'Arun': 0}), fails(LedgerFailure.invalidSplit));
    await expectLater(split(210000, {'Arun': 210000}), fails(LedgerFailure.invalidSplit));
    await expectLater(
      ledger.recordSplit(
        billPaise: 210000,
        method: PaymentMethod.upi,
        fundingAccountId: primary,
        categoryId: food,
        occurredAt: day(12),
        shares: const [
          BillShare(person: 'Arun', amountPaise: 70000),
          BillShare(person: ' arun ', amountPaise: 70000),
        ],
      ),
      fails(LedgerFailure.invalidSplit),
    );
    expect((await december()).entries, isEmpty);
    expect((await ledger.lending()).people, isEmpty);
  });

  test('a bank SMS finds a split bill typed by hand by its whole amount', () async {
    final id = await split(210000, {'Arun': 70000, 'Divya': 70000});
    Future<List<String>> like(int paise) =>
        ledger.recordedLike(amountPaise: paise, accountId: primary, around: day(12));
    expect(await like(210000), [id]);
    expect(await like(70000), isEmpty);
  });

  test('changing a friend’s share from Dues keeps it in the split', () async {
    final id = await split(210000, {'Arun': 70000, 'Divya': 70000});
    final loan = (await person('Arun'))!.entries.single;
    await ledger.editLoan(loan.id, amountPaise: 60000, fromAccountId: primary, occurredAt: day(12));
    expect((await person('Arun'))!.entries.single.splitOf, id);
    expect((await ledger.getExpense(id))!.billPaise, 200000);
  });
}
