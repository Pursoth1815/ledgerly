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
            tasks: TodayTasksCard(onOpenAll: (_) => opened.add('all'), clock: () => now),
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

  testWidgets('overdue first, then today, with the count; All tasks opens the Planner', (tester) async {
    final (_, opened) = await pumpToday(
      tester,
      seed: (tasks) async {
        await tasks.add(TaskInput(title: 'Water the plants', due: today, repeat: TaskRepeat.daily));
        await tasks.add(TaskInput(title: 'Call electrician', due: today, minute: 18 * 60));
        await tasks.add(TaskInput(title: 'Pay electricity bill', due: DateTime(2026, 12, 14)));
      },
    );
    expect(find.text('Tasks · 3 due'), findsOneWidget);
    expect(find.text('All clear'), findsNothing);
    expect(find.text('Overdue · yesterday'), findsOneWidget);
    expect(find.text('Today · 18:00'), findsOneWidget);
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
    expect(find.text('Tasks · 2 due'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Mark done: Call electrician'));
    expect(find.text('Tasks · 1 due'), findsOneWidget);
    expect(find.bySemanticsLabel('Mark not done: Call electrician'), findsOneWidget, reason: 'ticked, still in place');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tap(tester, find.bySemanticsLabel('Mark done: Renew bike insurance'));
    expect(find.byType(TodayTasksCard), findsNothing);
    expect(find.text('All clear'), findsOneWidget);
    expect((await tasks.tasks()).every((t) => t.isDone), isTrue);
    await tap(tester, find.text('Undo'));
    expect(find.text('Tasks · 1 due'), findsOneWidget);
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

  testWidgets('tapping a task opens Edit task', (tester) async {
    await pumpToday(
      tester,
      seed: (tasks) => tasks.add(TaskInput(title: 'Call electrician', due: today)),
    );
    await tap(tester, find.text('Call electrician'));
    expect(find.text('Edit task'), findsOneWidget);
  });
}
