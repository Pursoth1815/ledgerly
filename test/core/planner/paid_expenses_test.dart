import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/paid_expenses.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';

/// An Agenda payment closes with its expense and opens again without it
/// (Phase 12, part 1). Made-up payments. Today is Tue 15 Dec 2026.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TasksEngine tasks;
  late LedgerEngine ledger;
  late PaidExpenses paid;
  late DateTime now;

  setUp(() async {
    now = DateTime(2026, 12, 15, 9);
    db = AppDatabase(NativeDatabase.memory());
    tasks = TasksEngine(db, clock: () => now);
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    paid = PaidExpenses(tasks, ledger);
  });
  tearDown(() => db.close());

  Future<String> payment(DateTime due, {TaskRepeat repeat = TaskRepeat.monthly, int every = 1}) =>
      tasks.add(TaskInput(title: 'Skytel recharge', due: due, repeat: repeat, every: every, amountPaise: 85900));

  Future<String> save(String id, {DateTime? on, String category = 'category-food'}) async {
    final expense = await tasks.linkExpense(id);
    await ledger.recordExpense(
      id: expense,
      amountPaise: 85900,
      method: PaymentMethod.cash,
      fundingAccountId: SystemAccounts.cash,
      categoryId: category,
      occurredAt: on ?? now,
    );
    await paid.sync();
    return expense;
  }

  Future<Task> open(String id) async => (await tasks.task(id))!;

  test('closing the form without saving changes nothing', () async {
    final id = await payment(now);
    await tasks.linkExpense(id);
    await paid.sync();
    final all = await tasks.tasks();
    expect(all, hasLength(1));
    expect((all.single.due, all.single.isDone), (DateTime(2026, 12, 15), false));
    expect(await ledger.liveTransactions([all.single.expenseId!]), isEmpty);
  });

  test('a saved expense closes it, leaves a paid copy and remembers the category', () async {
    final id = await payment(DateTime(2026, 12, 31));
    expect((await open(id)).categoryId, isNull);
    final expense = await save(id);
    final series = await open(id);
    expect((series.due, series.isDone, series.expenseId), (DateTime(2027, 1, 31), false, null));
    expect(series.categoryId, 'category-food');
    final copy = (await tasks.tasks()).singleWhere((task) => task.isDone);
    expect((copy.expenseId, copy.isSkipped, copy.due), (expense, false, DateTime(2026, 12, 31)));

    // Another category on a later payment takes over.
    final other = (await ledger.categories()).firstWhere((k) => k.id != 'category-food').id;
    await save(id, category: other);
    expect((await open(id)).categoryId, other);
  });

  test('every 84 days: paid early loses no days, paid late counts from the day paid', () async {
    final early = await payment(DateTime(2026, 12, 20), repeat: TaskRepeat.days, every: 84);
    await save(early);
    expect((await open(early)).due, DateTime(2027, 3, 14));

    final late = await payment(DateTime(2026, 12, 5), repeat: TaskRepeat.days, every: 84);
    await save(late, on: DateTime(2026, 12, 12, 20));
    expect((await open(late)).due, DateTime(2027, 3, 6), reason: 'the expense says 12 Dec, not today');
  });

  test('a monthly one paid late stays on its day, and a second missed one still shows', () async {
    final id = await payment(DateTime(2026, 11, 10));
    await save(id);
    expect((await open(id)).due, DateTime(2026, 12, 10));
    await save(id);
    expect((await open(id)).due, DateTime(2027, 1, 10));
  });

  test('Undo on the expense opens the payment as it was', () async {
    final id = await payment(now, repeat: TaskRepeat.days, every: 84);
    final expense = await save(id);
    await ledger.undo(expense, expectedRevision: 1);
    await paid.sync();
    final all = await tasks.tasks();
    expect(all, hasLength(1));
    expect((all.single.id, all.single.due, all.single.repeat), (id, DateTime(2026, 12, 15), TaskRepeat.days));
  });

  test('deleting the saved expense later opens it again; undoing the delete closes it again', () async {
    final id = await payment(now);
    final expense = await save(id);
    now = DateTime(2026, 12, 20, 9);
    await ledger.delete(expense);
    await paid.sync();
    expect((await open(id)).due, DateTime(2026, 12, 15));
    expect(await tasks.tasks(), hasLength(1));

    await ledger.undo(expense, expectedRevision: 2);
    await paid.sync();
    expect((await open(id)).due, DateTime(2027, 1, 15));
    expect((await tasks.tasks()).where((task) => task.isDone).single.expenseId, expense);
  });

  test('one that does not repeat closes and opens again', () async {
    final id = await payment(now, repeat: TaskRepeat.none);
    final expense = await save(id);
    expect(((await open(id)).isDone, (await open(id)).isSkipped), (true, false));
    await ledger.delete(expense);
    await paid.sync();
    expect((await open(id)).isDone, isFalse);
  });

  test('deleting an older expense opens only that time, and the next date stays', () async {
    final id = await payment(DateTime(2026, 11, 10));
    final november = await save(id);
    await save(id);
    await ledger.delete(november);
    await paid.sync();
    expect((await open(id)).due, DateTime(2027, 1, 10));
    final again = (await tasks.tasks()).singleWhere((task) => !task.isDone && task.id != id);
    expect((again.due, again.repeat), (DateTime(2026, 11, 10), TaskRepeat.none));
  });

  test('deleting the expense of a stopped payment opens that time on its own', () async {
    final id = await payment(now);
    final expense = await save(id);
    await tasks.stopRepeating(id);
    await ledger.delete(expense);
    await paid.sync();
    expect((await open(id)).due, DateTime(2027, 1, 15));
    expect((await tasks.tasks()).where((task) => !task.isDone), hasLength(2));
  });

  test('a payment deleted since does not come back with its expense', () async {
    final id = await payment(now);
    final expense = await save(id);
    await tasks.delete(id);
    await ledger.delete(expense);
    await paid.sync();
    expect((await tasks.tasks()).where((task) => !task.isDone), isEmpty);
  });

  test('held, it waits until its row has shown it', () async {
    final id = await payment(now);
    paid.hold(id);
    await save(id);
    expect((await open(id)).due, DateTime(2026, 12, 15));
    await paid.release(id);
    expect((await open(id)).due, DateTime(2027, 1, 15));
  });

  test('it follows the ledger by itself, wherever the expense was deleted', () async {
    paid.start();
    addTearDown(paid.stop);
    final id = await payment(now);
    final expense = await tasks.linkExpense(id);
    await ledger.recordExpense(
      id: expense,
      amountPaise: 85900,
      method: PaymentMethod.cash,
      fundingAccountId: SystemAccounts.cash,
      categoryId: 'category-food',
      occurredAt: now,
    );
    await expectLater(tasks.watchTasks().map((all) => all.length), emitsThrough(2));
    await ledger.delete(expense);
    await expectLater(tasks.watchTasks().map((all) => all.length), emitsThrough(1));
  });
}
