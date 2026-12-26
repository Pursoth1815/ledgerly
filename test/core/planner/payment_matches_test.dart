import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/paid_expenses.dart';
import 'package:loopd/core/planner/payment_matches.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';

/// A saved expense closes the Agenda payment it paid, or asks (Phase 12, part
/// 1, PR B). Made-up payments. Today is Tue 15 Dec 2026.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TasksEngine tasks;
  late LedgerEngine ledger;
  late PaidExpenses paid;
  late DateTime now;
  final today = DateTime(2026, 12, 15);

  setUp(() async {
    now = DateTime(2026, 12, 15, 9);
    db = AppDatabase(NativeDatabase.memory());
    tasks = TasksEngine(db, clock: () => now);
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    paid = PaidExpenses(tasks, ledger);
  });
  tearDown(() => db.close());

  Future<String> payment(
    String title,
    int rupees, {
    DateTime? due,
    TaskRepeat repeat = TaskRepeat.monthly,
    int every = 1,
  }) => tasks.add(TaskInput(title: title, due: due ?? today, repeat: repeat, every: every, amountPaise: rupees * 100));

  /// Saves an expense, a minute later than the last.
  Future<String> spend(String? shop, int rupees, {DateTime? on}) async {
    now = now.add(const Duration(minutes: 1));
    final id = await ledger.recordExpense(
      amountPaise: rupees * 100,
      method: PaymentMethod.cash,
      fundingAccountId: SystemAccounts.cash,
      categoryId: 'category-bills',
      occurredAt: on ?? now,
      merchant: shop,
    );
    await paid.sync();
    return id;
  }

  Future<Task> open(String id) async => (await tasks.task(id))!;
  Future<PaymentQuestion?> question() => paid.watchQuestion().first;
  Future<List<Task>> closed() async => [
    for (final task in await tasks.tasks())
      if (task.isDone) task,
  ];

  group('the same shop and amount', () {
    test('closes it, says when it is next, and deleting the expense opens it', () async {
      final id = await payment('Skytel recharge', 859, repeat: TaskRepeat.days, every: 84);
      final expense = await spend('SKYTEL', 859);
      expect((await open(id)).due, DateTime(2027, 3, 9));
      expect((await closed()).single.expenseId, expense);
      expect((await paid.closedBy([expense])).single.line, 'Skytel recharge closed · next Tue 9 Mar');
      expect(await question(), isNull);

      await ledger.delete(expense);
      await paid.sync();
      expect((await open(id)).due, today);
      expect(await closed(), isEmpty);
    });

    test('closes a payment that does not repeat', () async {
      await payment('Exam fee', 1200, repeat: TaskRepeat.none);
      final expense = await spend('Exam Fee', 1200);
      expect((await paid.closedBy([expense])).single.line, 'Exam fee closed');
    });

    test('paid twice: the first closes it, the second is normal spending', () async {
      final id = await payment('Skytel recharge', 859);
      await spend('Skytel', 859);
      await spend('Skytel', 859);
      expect((await open(id)).due, DateTime(2027, 1, 15));
      expect(await closed(), hasLength(1));
      expect(await question(), isNull);
    });

    test('saved before the payment was added, it closes nothing', () async {
      await spend('Skytel', 859);
      now = now.add(const Duration(minutes: 1));
      final id = await payment('Skytel recharge', 859);
      await paid.sync();
      expect((await open(id)).due, today);
      expect(await question(), isNull);
      // Paid asks about it instead.
      expect((await paid.alreadyPaid(await open(id)))?.merchant, 'Skytel');
    });

    test('only words that are all in the other name are the same shop', () {
      final task = Task(
        id: 'a',
        title: 'Health premium',
        details: '',
        due: today,
        minute: null,
        remind: null,
        repeat: TaskRepeat.monthly,
        doneAt: null,
        repeatOf: null,
        createdAt: today,
        amountPaise: 100,
      );
      PaymentFit? fit(String? shop) => fitOf(task, shop: shop, paise: 100, day: today);
      expect(fit('health  PREMIUM')!.sameShop, isTrue);
      expect(fit('Health')!.sameShop, isTrue);
      expect(fit('Health Mart')!.sameShop, isFalse);
      expect(fit(null)!.sameShop, isFalse);
    });
  });

  group('how early', () {
    test('7 days before, 3 for a weekly one, and always when late', () async {
      final monthly = await payment('Rent', 9000, due: DateTime(2026, 12, 22));
      final weekly = await payment('Fresh milk', 300, due: DateTime(2026, 12, 19), repeat: TaskRepeat.weekly);
      final late = await payment('Lakeflix', 199, due: DateTime(2026, 11, 2));
      await spend('Rent', 9000, on: DateTime(2026, 12, 14, 8));
      await spend('Fresh Milk', 300);
      await spend('Lakeflix', 199);
      expect((await open(monthly)).due, DateTime(2026, 12, 22));
      expect((await open(weekly)).due, DateTime(2026, 12, 19));
      expect((await open(late)).due, DateTime(2026, 12, 2));

      await spend('Rent', 9000);
      await spend('Fresh Milk', 300, on: DateTime(2026, 12, 16, 8));
      expect((await open(monthly)).due, DateTime(2027, 1, 22));
      expect((await open(weekly)).due, DateTime(2026, 12, 26));
    });

    test('a short repeat never takes the time before', () async {
      Task every(int days) => Task(
        id: 'a',
        title: 'Water can',
        details: '',
        due: today,
        minute: null,
        remind: null,
        repeat: TaskRepeat.days,
        every: days,
        doneAt: null,
        repeatOf: null,
        createdAt: today,
        amountPaise: 100,
      );
      expect(
        [
          for (final days in [1, 2, 5, 7, 15, 84]) earlyDays(every(days)),
        ],
        [0, 0, 2, 3, 7, 7],
      );
    });
  });

  group('only the shop or the amount', () {
    test('asks; Yes learns the shop and the new amount, and the next one closes by itself', () async {
      final id = await payment('Lakeflix', 199);
      final expense = await spend('Lakeflix', 249);
      final asked = (await question())!;
      expect((asked.only!.id, asked.expense.id), (id, expense));
      expect(await closed(), isEmpty);

      final done = await paid.accept(asked.only!, asked.expense);
      expect(done!.line, 'Lakeflix closed · next Fri 15 Jan');
      final series = await open(id);
      expect((series.amountPaise, series.amountVaries, series.shopKey), (24900, true, 'lakeflix'));
      final copy = (await closed()).single;
      expect((copy.amountPaise, copy.shownPaise), (19900, 24900));
      expect(await question(), isNull);

      now = DateTime(2027, 1, 15, 9);
      await spend('Lakeflix', 279);
      expect(await question(), isNull);
      expect(((await open(id)).due, (await open(id)).amountPaise), (DateTime(2027, 2, 15), 27900));
    });

    test('Undo after Yes: open again, nothing learnt, and asked again', () async {
      final id = await payment('Lakeflix', 199);
      final expense = await spend('Lakeflix', 249);
      final before = (await question())!;
      await paid.accept(before.only!, before.expense);
      await paid.undoAccept(before.only!, expense);
      await paid.sync();
      final series = await open(id);
      expect((series.due, series.amountPaise, series.amountVaries, series.shopKey), (today, 19900, false, null));
      expect(await closed(), isEmpty);
      expect((await question())!.expense.id, expense);
      expect(await ledger.getExpense(expense), isNotNull);
    });

    test('deleting an expense of another amount brings the old amount back', () async {
      final id = await payment('Lakeflix', 199);
      final expense = await spend('Lakeflix', 249);
      final asked = (await question())!;
      await paid.accept(asked.only!, asked.expense);
      await ledger.delete(expense);
      await paid.sync();
      expect(((await open(id)).due, (await open(id)).amountPaise), (today, 19900));
    });

    test('No is never asked about again, and can be undone', () async {
      await payment('Lakeflix', 199);
      final expense = await spend('Lakeflix', 249);
      await tasks.refuseExpense(expense);
      expect(await question(), isNull);
      await tasks.undoRefuse(expense);
      expect(await question(), isNotNull);
    });

    test('the same amount at another shop asks; Yes learns that shop', () async {
      final id = await payment('Rent', 9000);
      await spend('Deepa S', 9000);
      final asked = (await question())!;
      await paid.accept(asked.only!, asked.expense);
      expect((await open(id)).amountVaries, isFalse);
      now = DateTime(2027, 1, 14, 9);
      await spend('DEEPA  S', 9000);
      expect(await question(), isNull);
      expect((await open(id)).due, DateTime(2027, 2, 15));
    });

    test('still asks when the owner buys other things at that shop', () async {
      final id = await payment('Skytel recharge', 859);
      await spend('Skytel', 899);
      final asked = (await question())!;
      await paid.accept(asked.only!, asked.expense);
      now = DateTime(2026, 12, 28);
      await spend('Skytel', 20);
      now = DateTime(2027, 1, 14, 9);
      await spend('Skytel', 949);
      expect((await question())!.expense.billPaise, 94900);
      expect((await open(id)).due, DateTime(2027, 1, 15));
      // The usual amount is still sure.
      await spend('Skytel', 899);
      expect((await open(id)).due, DateTime(2027, 2, 15));
    });
  });

  group('more than one payment fits', () {
    test('asks which one; the picked one closes and the other stays', () async {
      final mine = await payment('Skytel recharge', 859);
      final home = await payment('Skytel, home', 859);
      await spend('Skytel', 859);
      final asked = (await question())!;
      expect({for (final task in asked.payments) task.id}, {mine, home});
      await paid.accept(asked.payments.firstWhere((task) => task.id == home), asked.expense);
      expect((await open(mine)).due, today);
      expect((await open(home)).due, DateTime(2027, 1, 15));
      expect(await question(), isNull);
    });

    test('the one with both the same closes without asking', () async {
      final mine = await payment('Skytel recharge', 859);
      final other = await payment('Skytel, home', 499);
      await spend('Skytel', 859);
      expect((await open(mine)).due, DateTime(2027, 1, 15));
      expect((await open(other)).due, today);
      expect(await question(), isNull);
    });

    test('questions come one at a time, the oldest first', () async {
      await payment('Lakeflix', 199);
      await payment('Rent', 9000);
      await spend('Lakeflix', 249);
      await spend('Rent', 9500);
      final first = (await question())!;
      expect(first.only!.title, 'Lakeflix');
      await tasks.refuseExpense(first.expense.id);
      expect((await question())!.only!.title, 'Rent');
    });
  });

  test('one expense closes one payment only', () async {
    final a = await payment('Rent', 9000);
    final b = await payment('Office rent', 9000);
    final expense = await spend('Deepa S', 9000);
    await tasks.linkExpense(a, to: expense);
    await expectLater(tasks.linkExpense(b, to: expense), throwsA(anything));
  });

  test('a payment whose row is still showing Paid is left alone', () async {
    final id = await payment('Skytel recharge', 859);
    paid.hold(id);
    await spend('Skytel', 859);
    expect((await open(id)).due, today);
    await paid.release(id);
    expect((await open(id)).due, DateTime(2027, 1, 15));
  });

  test('a split bill is matched by the whole bill', () async {
    final id = await payment('Rent', 9000);
    await ledger.recordSplit(
      billPaise: 900000,
      method: PaymentMethod.cash,
      fundingAccountId: SystemAccounts.cash,
      categoryId: 'category-rent',
      occurredAt: now,
      merchant: 'Rent',
      shares: const [BillShare(person: 'Asha', amountPaise: 450000)],
    );
    await paid.sync();
    expect((await open(id)).due, DateTime(2027, 1, 15));
  });
}
