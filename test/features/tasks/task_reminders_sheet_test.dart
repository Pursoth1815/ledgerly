import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/settings/task_reminder_setting.dart';
import 'package:loopd/design_system/components/loopd_switch.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/tasks/tasks.dart';

/// Task reminders (mockup 10g): every change is saved at once, and turning
/// them off fades the rest.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<AppDatabase> pump(WidgetTester tester) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(onPressed: () => showTaskRemindersSheet(context), child: const Text('Open')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return database;
  }

  Future<TaskReminderSettings> saved(AppDatabase database) => TaskReminderSettingStore(database).load();

  Future<void> flip(WidgetTester tester, String label) async {
    await tester.tap(find.byWidgetPredicate((widget) => widget is LoopdSwitch && widget.label == label));
    await tester.pumpAndSettle();
  }

  testWidgets('each choice is saved at once, and the preview follows the snooze', (tester) async {
    final database = await pump(tester);
    expect(find.text('On · At the time'), findsOneWidget);
    expect(find.text('Snooze 30 min'), findsOneWidget);

    await tester.tap(find.text('10 min before'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 hour'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('21:00'));
    await tester.pumpAndSettle();
    await flip(tester, 'Daily task summary');
    await flip(tester, 'Quiet hours');

    final settings = await saved(database);
    expect(settings.lead, TaskRemind.tenMinutes);
    expect(settings.snooze, const Duration(hours: 1));
    expect(settings.summaryMinute, 21 * 60);
    expect(settings.summary, isTrue);
    expect(settings.quietHours, isTrue);
    expect(find.text('On · 10 min before'), findsOneWidget);
    expect(find.text('Snooze 1 hour'), findsOneWidget);
    expect(find.text('Overdue and today’s tasks in one notification at 21:00'), findsOneWidget);
  });

  testWidgets('turned off, the rest is faded and cannot be changed', (tester) async {
    final database = await pump(tester);
    await flip(tester, 'Task reminders');
    expect((await saved(database)).on, isFalse);
    expect(find.text('Off · tasks won’t notify you'), findsOneWidget);

    await tester.tap(find.text('10 min before'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect((await saved(database)).lead, TaskRemind.atTime);
  });
}
