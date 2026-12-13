@Tags(['golden'])
library;

import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/components/loopd_sheet.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/tasks/presentation/summary_question.dart';
import 'package:loopd/features/tasks/tasks.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for Tasks (mockups 1, 9, 9b and 9c), in both themes (Mac
/// only). The tasks are the mockup's own made-up ones, on Sun 15 Nov 2026.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 9);
  DateTime day(int offset) => DateTime(2026, 11, 15 + offset);

  Future<void> seed(TasksEngine tasks, TravelEngine travel) async {
    await tasks.add(TaskInput(title: 'Pay electricity bill', due: day(-1), repeat: TaskRepeat.monthly));
    await tasks.add(TaskInput(title: 'Call electrician', due: day(0), minute: 18 * 60, remind: TaskRemind.atTime));
    await tasks.add(TaskInput(title: 'Renew bike insurance', due: day(0)));
    final water = await tasks.add(TaskInput(title: 'Water the plants', due: day(0), repeat: TaskRepeat.daily));
    await tasks.tick(water);
    await tasks.add(
      TaskInput(title: 'Pack for the Trichy trip', due: day(1), minute: 20 * 60, remind: TaskRemind.tenMinutes),
    );
    await tasks.add(TaskInput(title: 'Pay rent', due: DateTime(2026, 12, 1), repeat: TaskRepeat.monthly));
    await travel.add(
      TripInput(kind: TripKind.train, planned: true, from: 'Chennai', to: 'Coimbatore', date: day(12), bookBy: day(5)),
    );
  }

  Future<void> pump(WidgetTester tester, Brightness brightness, Widget Function() home, {bool seeded = true}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final tasks = TasksEngine(database, clock: () => now);
    final travel = TravelEngine(database, clock: () => now);
    if (seeded) await seed(tasks, travel);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          notesEngineProvider.overrideWithValue(NotesEngine(database, clock: () => now)),
          tasksEngineProvider.overrideWithValue(tasks),
          travelEngineProvider.overrideWithValue(travel),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: home()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget planner() => PlannerScreen(
    tasks: TasksView(clock: () => now),
    clock: () => now,
  );

  Future<void> openTasks(WidgetTester tester) async {
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
  }

  for (final (name, brightness) in [('dark', Brightness.dark), ('light', Brightness.light)]) {
    testWidgets('Tasks, Today, $name', (tester) async {
      await pump(tester, brightness, planner);
      await openTasks(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_today_$name.png'));
    });

    testWidgets('Tasks, Upcoming, $name', (tester) async {
      await pump(tester, brightness, planner);
      await openTasks(tester);
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_upcoming_$name.png'));
    });

    testWidgets('Tasks, Completed empty, $name', (tester) async {
      await pump(tester, brightness, planner, seeded: false);
      await openTasks(tester);
      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_empty_$name.png'));
    });

    testWidgets('New task, $name', (tester) async {
      await pump(tester, brightness, planner, seeded: false);
      await openTasks(tester);
      // The shell's round button opens it on Tasks (owner, 12 Dec 2026).
      unawaited(showTaskSheet(tester.element(find.byType(PlannerScreen)), clock: () => now));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(TaskSheet.titleKey), 'Call electrician');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/task_new_$name.png'));
    });

    testWidgets('Edit task, $name', (tester) async {
      await pump(tester, brightness, planner);
      await openTasks(tester);
      await tester.tap(find.text('Call electrician'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/task_edit_$name.png'));
    });

    testWidgets('Today card, $name', (tester) async {
      await pump(
        tester,
        brightness,
        () => Builder(
          builder: (context) => Scaffold(
            backgroundColor: context.colors.background,
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.topCenter,
                child: TodayTasksCard(onOpenAll: (_) {}, clock: () => now),
              ),
            ),
          ),
        ),
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_tasks_$name.png'));
    });
    testWidgets('Task reminders (10g), $name', (tester) async {
      await pump(
        tester,
        brightness,
        () => Builder(
          builder: (context) => Scaffold(
            backgroundColor: context.colors.background,
            body: Center(
              child: FilledButton(onPressed: () => showTaskRemindersSheet(context), child: const Text('Open')),
            ),
          ),
        ),
        seeded: false,
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/task_reminders_$name.png'));
    });

    testWidgets('Daily summary question, $name', (tester) async {
      await pump(
        tester,
        brightness,
        () => Builder(
          builder: (context) => Scaffold(
            backgroundColor: context.colors.background,
            body: Center(
              child: FilledButton(
                onPressed: () => showLoopdSheet<int>(
                  context: context,
                  builder: (_) => const SummaryQuestion(start: 8 * 60),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
        seeded: false,
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/task_summary_question_$name.png'));
    });
  }
}
