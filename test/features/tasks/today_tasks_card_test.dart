import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/core/settings/theme_setting.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/tasks/presentation/task_row.dart';
import 'package:loopd/features/tasks/tasks.dart';
import 'package:loopd/features/today/today.dart';

/// Today's Tasks card (mockup 1), on Today. Titles are made up. Today is
/// Tue 15 Dec 2026.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 15, 9);
  final today = DateTime(2026, 12, 15);

  Future<(TasksEngine, List<String>)> pumpToday(
    WidgetTester tester, {
    Future<void> Function(TasksEngine tasks)? seed,
    Future<void> Function(LedgerEngine ledger)? spend,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final tasks = TasksEngine(database, clock: () => now);
    await seed?.call(tasks);
    if (spend != null) {
      final ledger = LedgerEngine(database, clock: () => now);
      await ledger.ensureDefaults();
      await spend(ledger);
    }
    final opened = <String>[];
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          tasksEngineProvider.overrideWithValue(tasks),
          initialThemeModeProvider.overrideWithValue(ThemeMode.dark),
          initialProfileNameProvider.overrideWithValue('Asha Kumar'),
        ],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: TodayScreen(
            onBackUp: (_) async {},
            clock: () => now,
            tasks: TodayTasksCard(onOpenAll: (_) => opened.add('all'), onPay: (_, _) async => false, clock: () => now),
          ),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
    return (tasks, opened);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('no tasks today: no card, and All clear', (tester) async {
    await pumpToday(
      tester,
      seed: (tasks) => tasks.add(TaskInput(title: 'Pay rent', due: DateTime(2027, 1, 1))),
    );
    expect(find.byType(TodayTasksCard), findsNothing);
    expect(find.text('All clear'), findsOneWidget);
  });

  testWidgets('overdue first, then today, with the count; See all opens the Planner', (tester) async {
    final (_, opened) = await pumpToday(
      tester,
      seed: (tasks) async {
        await tasks.add(TaskInput(title: 'Water the plants', due: today, repeat: TaskRepeat.daily));
        await tasks.add(TaskInput(title: 'Call electrician', due: today, minute: 18 * 60));
        await tasks.add(TaskInput(title: 'Pay electricity bill', due: DateTime(2026, 12, 14)));
      },
    );
    expect(find.text('3 left today'), findsOneWidget);
    expect(find.text('All clear'), findsNothing);
    expect(find.text('Late, since yesterday'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Pay electricity bill'), lessThan(top('Call electrician')));
    expect(top('Call electrician'), lessThan(top('Water the plants')), reason: 'a time comes before any time');

    await tap(tester, find.byKey(TodayTasksCard.allKey));
    expect(opened, ['all']);
  });

  testWidgets('ticking the last one hides the card, and Undo brings it back', (tester) async {
    final (tasks, _) = await pumpToday(
      tester,
      seed: (tasks) async {
        await tasks.add(TaskInput(title: 'Call electrician', due: today));
        await tasks.add(TaskInput(title: 'Renew bike insurance', due: today));
      },
    );
    expect(find.text('2 left today'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Mark done: Call electrician'));
    expect(find.text('1 left today'), findsOneWidget);
    expect(find.bySemanticsLabel('Mark not done: Call electrician'), findsOneWidget, reason: 'ticked, still in place');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tap(tester, find.bySemanticsLabel('Mark done: Renew bike insurance'));
    expect(find.byType(TodayTasksCard), findsNothing);
    expect(find.text('All clear'), findsOneWidget);
    expect((await tasks.tasks()).every((t) => t.isDone), isTrue);
    await tap(tester, find.text('Undo'));
    expect(find.text('1 left today'), findsOneWidget);
  });

  testWidgets('the card comes after Spending (owner, 11 Dec 2026)', (tester) async {
    await pumpToday(
      tester,
      seed: (tasks) => tasks.add(TaskInput(title: 'Call electrician', due: today)),
      spend: (ledger) => ledger.recordExpense(
        amountPaise: 15000,
        method: PaymentMethod.cash,
        fundingAccountId: SystemAccounts.cash,
        categoryId: 'category-food',
        occurredAt: now,
        merchant: 'Tea stall',
      ),
    );
    await tester.scrollUntilVisible(find.byType(TodayTasksCard), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    final spending = find.bySemanticsLabel(RegExp('^December so far'));
    expect(spending, findsOneWidget);
    expect(tester.getTopLeft(find.byType(TodayTasksCard)).dy, greaterThan(tester.getBottomLeft(spending).dy));
  });

  /// The rows' titles, from the top.
  List<String> rows(WidgetTester tester) => [
    for (final words in tester.widgetList<TaskWords>(find.byType(TaskWords))) words.title,
  ];

  Future<void> addPayment(TasksEngine tasks, String title, int offset, {int rupees = 859}) =>
      tasks.add(TaskInput(title: title, due: DateTime(2026, 12, 15 + offset), amountPaise: rupees * 100));

  testWidgets('a payment due tomorrow is not due yet: not counted, nor in "more", and last', (tester) async {
    await pumpToday(
      tester,
      seed: (tasks) async {
        await tasks.noteBankDebit(name: 'Lake Play', amountPaise: 64000, due: DateTime(2026, 12, 16), toldAt: now);
        await tasks.add(TaskInput(title: 'Call electrician', due: today));
        await addPayment(tasks, 'Skytel recharge', 0);
      },
    );
    expect(find.text('2 left today'), findsOneWidget);
    expect(rows(tester), ['Skytel recharge', 'Call electrician', 'Lake Play']);
    expect(find.text('Due tomorrow · from your bank'), findsOneWidget);
    expect(find.textContaining('more'), findsNothing);
  });

  testWidgets('more than usual is bold; less than usual is as grey as the date', (tester) async {
    await pumpToday(
      tester,
      seed: (tasks) async {
        for (final (shop, told) in [('Lake Play', 90900), ('Skytel', 80900)]) {
          await addPayment(tasks, shop, 0);
          await tasks.noteBankDebit(name: shop, amountPaise: told, due: today, toldAt: now);
        }
      },
    );
    TextStyle style(String text) => tester.widget<Text>(find.text(text)).style!;
    final date = tester.widget<Text>(find.text('Due today').first).style!;
    expect(style('₹50 less than usual').color, date.color);
    expect(style('₹50 less than usual').fontWeight, date.fontWeight);
    expect(style('₹50 more than usual').fontWeight, FontWeight.w700);
    expect(style('₹50 more than usual').color, isNot(date.color));
  });

  testWidgets('payments first: not seen, due today, then overdue and today\'s tasks; three rows and "more"', (
    tester,
  ) async {
    await pumpToday(
      tester,
      seed: (tasks) async {
        await tasks.add(TaskInput(title: 'Call electrician', due: today, minute: 18 * 60));
        await tasks.add(TaskInput(title: 'Return library book', due: DateTime(2026, 12, 14)));
        await addPayment(tasks, 'Lakeflix', 1);
        await addPayment(tasks, 'Skytel recharge', 0);
        await addPayment(tasks, 'Health premium', -1);
      },
    );
    expect(find.text('4 left today'), findsOneWidget);
    expect(rows(tester), ['Health premium', 'Skytel recharge', 'Return library book']);
    expect(find.text('Not seen yet · 14 Dec'), findsOneWidget);
    // Tomorrow's payment is not due, so it is not counted.
    expect(find.text('1 more'), findsOneWidget);
  });

  testWidgets('more than three payments waiting: the three oldest, the rest in "more"', (tester) async {
    await pumpToday(
      tester,
      seed: (tasks) async {
        for (final (title, offset) in [('D', 0), ('B', -5), ('C', -1), ('A', -9), ('E', 0)]) {
          await addPayment(tasks, title, offset);
        }
      },
    );
    expect(rows(tester), ['A', 'B', 'C']);
    expect(find.text('2 more'), findsOneWidget);
  });

  testWidgets('a payment due tomorrow shows from the day before, a task does not', (tester) async {
    await pumpToday(
      tester,
      seed: (tasks) async {
        await addPayment(tasks, 'Lakeflix', 1);
        await tasks.add(TaskInput(title: 'Pack', due: DateTime(2026, 12, 16)));
      },
    );
    expect(find.text('1 for tomorrow'), findsOneWidget);
    expect(find.text('Due tomorrow'), findsOneWidget);
    expect(rows(tester), ['Lakeflix']);
    expect(find.text('Paid'), findsNothing, reason: 'not due yet');
  });

  testWidgets('Paid is 44 px high and clear of the row', (tester) async {
    await pumpToday(tester, seed: (tasks) => addPayment(tasks, 'Skytel recharge', 0));
    final paid = tester.getRect(find.bySemanticsLabel('Paid: Skytel recharge'));
    expect(paid.height, greaterThanOrEqualTo(44));
    expect(paid.width, greaterThanOrEqualTo(64));
    expect(paid.left - tester.getRect(find.text('₹859')).right, greaterThanOrEqualTo(12));
    expect(
      tester.getRect(find.bySemanticsLabel(RegExp('^Skytel recharge, ₹859'))).right,
      lessThan(tester.getRect(find.text('₹859')).left),
      reason: 'the amount itself is not tappable',
    );
  });

  testWidgets('paid today: a green tick in its place, the count goes down, and no room takes it away', (tester) async {
    final (tasks, _) = await pumpToday(
      tester,
      seed: (tasks) async {
        await addPayment(tasks, 'Skytel recharge', 0);
        await tasks.add(TaskInput(title: 'Call electrician', due: today, minute: 18 * 60));
        await tasks.add(TaskInput(title: 'Return library book', due: DateTime(2026, 12, 14)));
      },
    );
    expect(find.text('3 left today'), findsOneWidget);
    expect(find.text('₹859 to pay, 1 late'), findsOneWidget);
    final id = (await tasks.tasks()).singleWhere((task) => task.isPayment).id;
    await tasks.pay(id, paidOn: now, categoryId: 'category-bills', expenseId: 'e1');
    await tester.pumpAndSettle();
    expect(find.text('2 left today'), findsOneWidget);
    expect(find.text('₹859 paid, 1 late'), findsOneWidget);
    expect(rows(tester), ['Skytel recharge', 'Return library book', 'Call electrician']);
    expect(find.text('Paid'), findsOneWidget, reason: 'the line, not a button');
    expect(find.bySemanticsLabel('Paid: Skytel recharge'), findsNothing);

    await tasks.add(TaskInput(title: 'Water the plants', due: today));
    await tester.pumpAndSettle();
    expect(rows(tester), ['Return library book', 'Call electrician', 'Water the plants']);
  });

  testWidgets('tapping a task opens Edit task', (tester) async {
    await pumpToday(
      tester,
      seed: (tasks) => tasks.add(TaskInput(title: 'Call electrician', due: today)),
    );
    await tap(tester, find.text('Call electrician'));
    expect(find.text('Edit task'), findsOneWidget);
  });
}
