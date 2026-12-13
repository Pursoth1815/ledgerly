import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/settings/task_reminder_setting.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/tasks/tasks.dart';

import '../../support/find_toast.dart';

/// The Planner's Tasks (mockups 9, 9b and 9c) over an in-memory database.
/// Titles and places are made up. Today is Tue 15 Dec 2026.
const addTaskKey = ValueKey('test-add-task');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 15, 9);
  final today = DateTime(2026, 12, 15);
  DateTime day(int offset) => DateTime(2026, 12, 15 + offset);

  late AppDatabase database;

  Future<TasksEngine> pumpPlanner(
    WidgetTester tester, {
    Future<void> Function(TasksEngine tasks, TravelEngine travel)? seed,
  }) async {
    database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final tasks = TasksEngine(database, clock: () => now);
    final travel = TravelEngine(database, clock: () => now);
    await seed?.call(tasks, travel);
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
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          // The app's floating button adds a task on Tasks (owner, 12 Dec
          // 2026); this stands in for it.
          home: Builder(
            builder: (context) => Scaffold(
              body: PlannerScreen(
                tasks: TasksView(clock: () => now),
                clock: () => now,
              ),
              floatingActionButton: FloatingActionButton(
                key: addTaskKey,
                onPressed: () => showTaskSheet(context, clock: () => now),
                child: const Icon(Icons.add),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    return tasks;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> clearToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  LoopdButton button(WidgetTester tester, String label) =>
      tester.widget<LoopdButton>(find.byWidgetPredicate((w) => w is LoopdButton && w.label == label));

  /// The line under [title].
  String lineOf(WidgetTester tester, String title) {
    final row = find.ancestor(of: find.text(title), matching: find.byType(Column)).first;
    final texts = tester.widgetList<Text>(find.descendant(of: row, matching: find.byType(Text)));
    return texts.last.data!;
  }

  testWidgets('Tasks starts empty; tapping the empty box opens New task, with Add task faded until a title', (
    tester,
  ) async {
    await pumpPlanner(tester);
    expect(find.text('Nothing due today. Tap here to add a task.'), findsOneWidget);
    expect(find.byKey(PlannerScreen.newNoteKey), findsNothing);
    await tap(tester, find.byKey(TasksView.emptyKey));
    expect(find.text('New task'), findsOneWidget);
    expect(button(tester, 'Add task').onTap, isNull);
    await tester.enterText(find.byKey(TaskSheet.titleKey), '   ');
    await tester.pump();
    expect(button(tester, 'Add task').onTap, isNull, reason: 'spaces are not a title');
    await tester.enterText(find.byKey(TaskSheet.titleKey), 'Renew bike insurance');
    await tester.pump();
    expect(button(tester, 'Add task').onTap, isNotNull);
  });

  testWidgets('a task added for today, with no time, says any time today', (tester) async {
    final tasks = await pumpPlanner(tester);
    await tap(tester, find.byKey(addTaskKey));
    await tester.enterText(find.byKey(TaskSheet.titleKey), 'Renew bike insurance');
    await tester.enterText(find.byKey(TaskSheet.detailsKey), 'Policy ends Friday');
    await tap(tester, find.text('Add task'));
    expect(find.text('New task'), findsNothing);
    final saved = (await tasks.tasks()).single;
    expect(saved.title, 'Renew bike insurance');
    expect(saved.details, 'Policy ends Friday');
    expect(saved.due, today);
    expect(saved.minute, isNull);
    expect(saved.remind, isNull);
    expect(find.text('Today · Tue 15 Dec'), findsOneWidget);
    expect(lineOf(tester, 'Renew bike insurance'), 'Any time today');
  });

  testWidgets('choosing a reminder asks for a time; a time turns on At the time; Tomorrow and Weekly', (tester) async {
    final tasks = await pumpPlanner(tester);
    await tap(tester, find.byKey(addTaskKey));
    await tester.enterText(find.byKey(TaskSheet.titleKey), 'Call electrician');

    // A reminder without a time: the time picker opens; cancelled, nothing
    // changes.
    await tap(tester, find.text('10 min before'));
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect(find.bySemanticsLabel('Remind me: No reminder'), findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('Remind me: No reminder')), isSemantics(isSelected: true));

    // Picking a time (09:00 to start) turns on At the time.
    await tap(tester, find.byKey(TaskSheet.timeKey));
    await tap(tester, find.text('OK'));
    expect(find.text('09:00 ›'), findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('Remind me: At the time')), isSemantics(isSelected: true));
    await tap(tester, find.text('Tomorrow'));
    await tap(tester, find.text('Weekly'));
    await tap(tester, find.text('Add task'));
    // The first task with a reminder offers the daily summary, once.
    expect(find.text('A daily summary too?'), findsOneWidget);
    await tap(tester, find.text('Not now'));

    final saved = (await tasks.tasks()).single;
    expect(saved.due, day(1));
    expect(saved.minute, 9 * 60);
    expect(saved.remind, TaskRemind.atTime);
    expect(saved.repeat, TaskRepeat.weekly);
    expect(find.text('Nothing due today. Tap here to add a task.'), findsOneWidget);
    await tap(tester, find.text('Upcoming'));
    expect(find.text('Tomorrow · Wed 16 Dec'), findsOneWidget);
    expect(lineOf(tester, 'Call electrician'), '09:00 · reminder set · weekly');
  });

  testWidgets('a time picks the default reminder from Task reminders; the summary is offered once', (tester) async {
    await pumpPlanner(tester, seed: (tasks, _) async {});
    await TaskReminderSettingStore(database).save(const TaskReminderSettings(lead: TaskRemind.oneHour));
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(addTaskKey));
    await tester.enterText(find.byKey(TaskSheet.titleKey), 'Call electrician');
    await tap(tester, find.byKey(TaskSheet.timeKey));
    await tap(tester, find.text('OK'));
    expect(tester.getSemantics(find.bySemanticsLabel('Remind me: 1 hour before')), isSemantics(isSelected: true));
    await tap(tester, find.text('Add task'));

    expect(find.text('A daily summary too?'), findsOneWidget);
    await tap(tester, find.text('21:00'));
    await tap(tester, find.text('Turn on'));
    final settings = await TaskReminderSettingStore(database).load();
    expect(settings.summary, isTrue);
    expect(settings.summaryMinute, 21 * 60);
    expect(settings.summaryAsked, isTrue);

    await tap(tester, find.byKey(addTaskKey));
    await tester.enterText(find.byKey(TaskSheet.titleKey), 'Pay rent');
    await tap(tester, find.byKey(TaskSheet.timeKey));
    await tap(tester, find.text('OK'));
    await tap(tester, find.text('Add task'));
    expect(find.text('A daily summary too?'), findsNothing, reason: 'offered once');
  });

  testWidgets('clearing the time clears the reminder', (tester) async {
    final tasks = await pumpPlanner(
      tester,
      seed: (tasks, _) =>
          tasks.add(TaskInput(title: 'Call electrician', due: today, minute: 18 * 60, remind: TaskRemind.oneHour)),
    );
    await tap(tester, find.text('Call electrician'));
    expect(find.text('Edit task'), findsOneWidget);
    expect(find.text('18:00 ›'), findsOneWidget);
    await tap(tester, find.byKey(TaskSheet.clearTimeKey));
    expect(find.text('Any time ›'), findsOneWidget);
    await tap(tester, find.text('Save task'));
    final saved = (await tasks.tasks()).single;
    expect(saved.minute, isNull);
    expect(saved.remind, isNull);
  });

  testWidgets('Today groups overdue in red, then today; Upcoming by day with Book by days', (tester) async {
    await pumpPlanner(
      tester,
      seed: (tasks, travel) async {
        await tasks.add(TaskInput(title: 'Pay electricity bill', due: day(-1), repeat: TaskRepeat.monthly));
        await tasks.add(TaskInput(title: 'Call electrician', due: today, minute: 18 * 60, remind: TaskRemind.atTime));
        await tasks.add(TaskInput(title: 'Water the plants', due: today, repeat: TaskRepeat.daily));
        await tasks.add(TaskInput(title: 'Pack for the trip', due: day(1), minute: 20 * 60));
        await tasks.add(TaskInput(title: 'Pay rent', due: DateTime(2027, 1, 1), repeat: TaskRepeat.monthly));
        // A planned trip to book by Fri 18 Dec, and one already past.
        await travel.add(
          TripInput(kind: TripKind.train, planned: true, from: 'MAS', to: 'CBE', date: day(10), bookBy: day(3)),
        );
        await travel.add(
          TripInput(kind: TripKind.bus, planned: true, from: 'MAS', to: 'TPJ', date: day(5), bookBy: day(-2)),
        );
      },
    );
    expect(find.text('Overdue'), findsOneWidget);
    expect(lineOf(tester, 'Pay electricity bill'), 'Yesterday · monthly');
    expect(lineOf(tester, 'Call electrician'), '18:00 · reminder set');
    expect(lineOf(tester, 'Water the plants'), 'Daily');
    expect(tester.getTopLeft(find.text('Overdue')).dy, lessThan(tester.getTopLeft(find.text('Today · Tue 15 Dec')).dy));
    expect(find.text('Pack for the trip'), findsNothing);

    await tap(tester, find.text('Upcoming'));
    expect(find.text('Tomorrow · Wed 16 Dec'), findsOneWidget);
    expect(find.text('Fri 18 Dec'), findsOneWidget);
    expect(find.text('Book CBE ticket'), findsOneWidget);
    expect(find.text('Book-by date from Travel'), findsOneWidget);
    expect(find.text('Book TPJ ticket'), findsNothing, reason: 'its Book by day has passed');
    expect(find.text('Fri 1 Jan'), findsOneWidget);
    expect(find.text('Call electrician'), findsNothing);
  });

  testWidgets('ticking a task strikes it through and fills Completed; unticking undoes it', (tester) async {
    final tasks = await pumpPlanner(
      tester,
      seed: (tasks, _) => tasks.add(TaskInput(title: 'Renew bike insurance', due: today)),
    );
    await tap(tester, find.bySemanticsLabel('Mark done: Renew bike insurance'));
    expect(findToast('Done · Renew bike insurance'), findsOneWidget);
    expect((await tasks.tasks()).single.isDone, isTrue);
    expect(
      // The row's title; the toast's detail line says it too.
      DefaultTextStyle.of(tester.element(find.text('Renew bike insurance').first)).style.decoration,
      TextDecoration.lineThrough,
    );
    await clearToast(tester);

    await tap(tester, find.text('Completed'));
    expect(find.text('Renew bike insurance'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Mark not done: Renew bike insurance'));
    expect(find.text('Nothing here yet. Tick a task to see it in Completed.'), findsOneWidget);
    expect((await tasks.tasks()).single.isDone, isFalse);
  });

  testWidgets('ticking a repeating task says its next day, and Undo puts it back', (tester) async {
    final tasks = await pumpPlanner(
      tester,
      seed: (tasks, _) => tasks.add(TaskInput(title: 'Water the plants', due: today, repeat: TaskRepeat.daily)),
    );
    await tap(tester, find.bySemanticsLabel('Mark done: Water the plants'));
    expect(findToast('Done · next on Wed 16 Dec'), findsOneWidget);
    // This time stays in Today, done; the task itself is due tomorrow.
    expect(find.bySemanticsLabel('Mark not done: Water the plants'), findsOneWidget);
    expect((await tasks.tasks()).where((t) => !t.isDone).single.due, day(1));

    await tap(tester, find.text('Undo'));
    final back = await tasks.tasks();
    expect(back, hasLength(1));
    expect(back.single.due, today);
    expect(back.single.isDone, isFalse);
  });

  testWidgets('Delete task closes the sheet, with Undo', (tester) async {
    final tasks = await pumpPlanner(
      tester,
      seed: (tasks, _) => tasks.add(TaskInput(title: 'Renew bike insurance', due: today)),
    );
    await tap(tester, find.text('Renew bike insurance'));
    await tap(tester, find.byKey(TaskSheet.deleteKey));
    expect(find.text('Edit task'), findsNothing);
    expect(find.text('Task deleted'), findsOneWidget);
    expect(await tasks.tasks(), isEmpty);
    await tap(tester, find.text('Undo'));
    expect(find.text('Renew bike insurance'), findsOneWidget);
    expect(await tasks.tasks(), hasLength(1));
  });

  testWidgets('Notes is still one tap away, and its empty box adds a note', (tester) async {
    await pumpPlanner(tester);
    await tap(tester, find.text('Notes'));
    expect(find.byKey(PlannerScreen.newNoteKey), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);
  });
}
