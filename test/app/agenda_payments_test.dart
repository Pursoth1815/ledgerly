import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/notes/notes.dart';

import '../support/fake_journey_platform.dart';
import '../support/pump_loopd_app.dart';

/// Agenda payments in the whole app (Phase 12, part 1, mockups 25 to 25i):
/// Paid opens the expense form, and only a saved expense closes the payment.
/// Everything is made up.
void main() {
  late LedgerEngine ledger;
  late TasksEngine tasks;
  late String id;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final next = DateTime(now.year, now.month, now.day + 84);

  Future<void> seed(AppDatabase db) async {
    ledger = LedgerEngine(db);
    await ledger.ensureDefaults();
    await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Primary',
      bankName: 'Federal Bank',
      bankCode: 'FEDBNK',
      last4: '2210',
      makeDefault: true,
    );
    tasks = TasksEngine(db);
    id = await tasks.add(
      TaskInput(
        title: 'Skytel recharge',
        due: today,
        repeat: TaskRepeat.days,
        every: 84,
        amountPaise: 85900,
        remind: TaskRemind.atTime,
      ),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder paid() => find.bySemanticsLabel('Paid: Skytel recharge');

  /// The form is open and filled in; picks a category and saves. Its list
  /// builds only what is near the screen.
  Future<void> save(WidgetTester tester) async {
    final form = find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable)).first;
    for (final text in ['Food', 'Save ₹859']) {
      final target = find.descendant(of: find.byType(ExpenseSheet), matching: find.text(text));
      if (target.evaluate().isEmpty) await tester.scrollUntilVisible(target, 200, scrollable: form);
      await tap(tester, target.last);
    }
  }

  testWidgets('Paid on Today opens the form filled in; closing it changes nothing', (tester) async {
    await pumpLoopdApp(tester, seed: seed);
    await settle(tester);
    expect(find.text('Agenda · 1 due'), findsOneWidget);
    await tap(tester, paid());
    expect(find.byType(ExpenseSheet), findsOneWidget);
    expect(find.text('859'), findsOneWidget);
    expect(find.widgetWithText(ExpenseSheet, 'Skytel recharge'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Close').last);
    expect(find.byType(ExpenseSheet), findsNothing);
    expect(find.text('Agenda · 1 due'), findsOneWidget);
    expect((await tasks.task(id))!.due, today);
    expect(await tasks.tasks(), hasLength(1));
  });

  testWidgets('a double tap on Paid opens one form', (tester) async {
    await pumpLoopdApp(tester, seed: seed);
    await settle(tester);
    await tester.ensureVisible(paid());
    await tester.pumpAndSettle();
    await tester.tap(paid());
    await tester.tap(paid());
    await settle(tester);
    expect(find.byType(ExpenseSheet), findsOneWidget);

    // Closed, Paid works again.
    await tap(tester, find.bySemanticsLabel('Close').last);
    expect(find.byType(ExpenseSheet), findsNothing);
    await tap(tester, paid());
    expect(find.byType(ExpenseSheet), findsOneWidget);
  });

  testWidgets('saving closes it for 84 days; Undo brings back the payment and removes the expense', (tester) async {
    await pumpLoopdApp(tester, seed: seed);
    await settle(tester);
    await tap(tester, paid());
    await save(tester);
    expect(find.text('Agenda · 1 due'), findsNothing);
    final series = (await tasks.task(id))!;
    expect((series.due, series.categoryId), (next, 'category-food'));
    final expenseId = (await tasks.tasks()).singleWhere((task) => task.isDone).expenseId!;
    expect((await ledger.getExpense(expenseId))!.amountPaise, 85900);

    await tap(tester, find.text('Undo'));
    expect(await ledger.getExpense(expenseId), isNull);
    expect((await tasks.task(id))!.due, today);
    expect(await tasks.tasks(), hasLength(1));
    expect(find.text('Agenda · 1 due'), findsOneWidget);
  });

  testWidgets('deleting the saved expense later opens the payment again', (tester) async {
    await pumpLoopdApp(tester, seed: seed);
    await settle(tester);
    await tap(tester, paid());
    await save(tester);
    final expenseId = (await tasks.tasks()).singleWhere((task) => task.isDone).expenseId!;
    await ledger.delete(expenseId);
    await settle(tester);
    expect(find.text('Agenda · 1 due'), findsOneWidget);
  });

  testWidgets('Paid on the notification opens the form over the Agenda; one closed since does not', (tester) async {
    late String opens;
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (db) async {
        await seed(db);
        opens = 'pay:$id';
        journeys.opened = opens;
      },
    );
    await settle(tester);
    expect(journeys.tasksSynced.last.tasks.single.isPayment, isTrue);
    expect(find.byType(ExpenseSheet), findsOneWidget);
    await save(tester);
    expect(find.byType(PlannerScreen), findsOneWidget);
    expect((await tasks.task(id))!.due, next);
    // Its reminder moved on with it.
    final notice = journeys.tasksSynced.last.tasks.single;
    expect(DateTime.parse(notice.date), next);
  });
}
