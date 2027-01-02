import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/settings/task_reminder_setting.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/tasks/presentation/payment_row.dart';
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
    PayTask? pay,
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
                tasks: TasksView(clock: () => now, onPay: pay ?? (_, _) async => false),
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
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    return tasks;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Typing keeps the field in view: let go of it before scrolling on.
  Future<void> type(WidgetTester tester, Key field, String text) async {
    await tester.ensureVisible(find.byKey(field));
    await tester.enterText(find.byKey(field), text);
    FocusManager.instance.primaryFocus?.unfocus();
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

  testWidgets('opens on Later when only Later has something, and stays where it was put', (tester) async {
    final tasks = await pumpPlanner(
      tester,
      seed: (tasks, _) => tasks.add(TaskInput(title: 'Water bill', due: day(2))),
    );
    expect(find.text('Water bill'), findsOneWidget);
    await tap(tester, find.text('Today'));
    expect(find.text('Nothing due today. Tap here to add a task.'), findsOneWidget);
    await tasks.add(TaskInput(title: 'Call the plumber', due: day(3)));
    await tester.pumpAndSettle();
    expect(find.text('Call the plumber'), findsNothing, reason: 'it never moves by itself');
  });

  testWidgets('opens on Today when Today has something too', (tester) async {
    await pumpPlanner(
      tester,
      seed: (tasks, _) async {
        await tasks.add(TaskInput(title: 'Water bill', due: day(2)));
        await tasks.add(TaskInput(title: 'Post the parcel', due: today));
      },
    );
    expect(find.text('Post the parcel'), findsOneWidget);
    expect(find.text('Water bill'), findsNothing);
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
    await tap(tester, find.text('Later'));
    expect(find.text('Next 7 days'), findsOneWidget);
    expect(lineOf(tester, 'Call electrician'), 'Wed 16 Dec · 09:00 · weekly');
  });

  testWidgets('a time picks the default reminder from Task reminders; the summary is offered once', (tester) async {
    await pumpPlanner(tester, seed: (tasks, _) async {});
    await TaskReminderSettingStore(database).save(const TaskReminderSettings(lead: TaskRemind.oneHour));
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(addTaskKey));
    await type(tester, TaskSheet.titleKey, 'Call electrician');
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
    await type(tester, TaskSheet.titleKey, 'Pay rent');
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

  testWidgets('Today groups overdue in red, then today; Later by group with Book by days', (tester) async {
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

    await tap(tester, find.text('Later'));
    expect(find.text('Next 7 days'), findsOneWidget);
    expect(find.text('To pay in the next 30 days'), findsNothing, reason: 'no payments, no total');
    expect(lineOf(tester, 'Pack for the trip'), 'Wed 16 Dec · 20:00');
    expect(find.text('Book CBE ticket'), findsOneWidget);
    expect(find.text('Fri 18 Dec · from Tickets'), findsOneWidget);
    expect(find.text('Book TPJ ticket'), findsNothing, reason: 'its Book by day has passed');
    expect(find.text('January'), findsOneWidget);
    expect(lineOf(tester, 'Pay rent'), 'Fri 1 Jan · monthly');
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

  testWidgets('a slide to the left deletes a task or a payment, with Undo (29k)', (tester) async {
    final tasks = await pumpPlanner(
      tester,
      seed: (tasks, _) async {
        await tasks.add(TaskInput(title: 'Renew bike insurance', due: today));
        await tasks.add(TaskInput(title: 'Skytel recharge', due: today, amountPaise: 85900));
      },
    );
    for (final (title, toast) in [('Renew bike insurance', 'Task deleted'), ('Skytel recharge', 'Payment deleted')]) {
      await tester.drag(find.text(title), const Offset(-250, 0));
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
      expect(find.text(toast), findsOneWidget);
      expect(await tasks.tasks(), hasLength(1));
      await tap(tester, find.text('Undo'));
      expect(find.text(title), findsOneWidget);
      await clearToast(tester);
    }
  });

  // Phase 12, part 1: an amount makes it a payment.
  Future<String> addPayment(
    TasksEngine tasks,
    int offset, {
    String title = 'Skytel recharge',
    int rupees = 859,
    TaskRepeat repeat = TaskRepeat.days,
    int every = 84,
  }) => tasks.add(TaskInput(title: title, due: day(offset), repeat: repeat, every: every, amountPaise: rupees * 100));

  testWidgets('typing an amount makes a new payment: On the day at 09:00, Custom every 84 days', (tester) async {
    final tasks = await pumpPlanner(tester);
    await tap(tester, find.byKey(addTaskKey));
    await type(tester, TaskSheet.titleKey, 'Skytel recharge');
    expect(find.text('New task'), findsOneWidget);
    expect(find.text('10 min before'), findsOneWidget);

    await type(tester, TaskSheet.amountKey, '859');
    expect(find.text('New payment'), findsOneWidget);
    expect(find.text('10 min before'), findsNothing);
    expect(tester.getSemantics(find.bySemanticsLabel('Remind me: On the day')), isSemantics(isSelected: true));
    expect(find.text('09:00 ›'), findsOneWidget);
    // Time only while the reminder is on.
    await tap(tester, find.text('No reminder'));
    expect(find.byKey(TaskSheet.timeKey), findsNothing);
    await tap(tester, find.text('On the day'));

    await tap(tester, find.text('Custom'));
    expect(button(tester, 'Add payment').onTap, isNull, reason: 'Custom needs a number');
    await type(tester, TaskSheet.everyKey, '84');
    await tap(tester, find.text('Add payment'));
    expect(find.text('A daily summary too?'), findsNothing, reason: 'that is about tasks');

    final saved = (await tasks.tasks()).single;
    expect((saved.amountPaise, saved.repeat, saved.every), (85900, TaskRepeat.days, 84));
    expect((saved.minute, saved.remind), (9 * 60, TaskRemind.atTime));
    expect(find.text('₹859 to pay today', findRichText: true), findsOneWidget);
    expect(find.text('Every 84 days'), findsOneWidget);
  });

  testWidgets('taking the amount away again leaves a task as it was', (tester) async {
    final tasks = await pumpPlanner(tester);
    await tap(tester, find.byKey(addTaskKey));
    await type(tester, TaskSheet.titleKey, 'Call electrician');
    await type(tester, TaskSheet.amountKey, '859');
    await type(tester, TaskSheet.amountKey, '');
    await tap(tester, find.text('Add task'));
    final saved = (await tasks.tasks()).single;
    expect((saved.isPayment, saved.minute, saved.remind), (false, null, null));
  });

  testWidgets('not seen yet: its own group first, grey at three days late and orange at four', (tester) async {
    await pumpPlanner(
      tester,
      seed: (tasks, _) async {
        await tasks.add(TaskInput(title: 'Return library book', due: day(-1)));
        await addPayment(tasks, -4, title: 'Lake Fund SIP');
        await addPayment(tasks, -3, title: 'Health premium');
      },
    );
    expect(tester.getTopLeft(find.text('Not seen yet')).dy, lessThan(tester.getTopLeft(find.text('Overdue')).dy));
    Color? colour(String line) => tester.widget<Text>(find.text(line)).style!.color;
    final colors = tester.element(find.text('Overdue')).colors;
    expect(colour('Due Fri 11 Dec'), colors.review);
    expect(colour('Due Sat 12 Dec'), colors.textMuted);
    expect(find.textContaining('to pay today', findRichText: true), findsNothing, reason: 'nothing is due today');
  });

  testWidgets('Later adds up the next 30 days, and one tap shows Paid, Skip and Edit', (tester) async {
    Task? paid;
    final tasks = await pumpPlanner(
      tester,
      pay: (_, payment) async {
        paid = payment;
        return false;
      },
      seed: (tasks, _) async {
        await addPayment(tasks, 0);
        await addPayment(tasks, 1, title: 'Lakeflix', rupees: 199, repeat: TaskRepeat.monthly);
      },
    );
    expect(find.text('To pay in the next 30 days'), findsNothing, reason: 'only in Later');
    await tap(tester, find.text('Later'));
    expect(find.text('₹1,058'), findsOneWidget);
    expect(find.text('2 payments'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Wed 16 Dec · monthly'), findsOneWidget);
    expect(find.text('Paid'), findsNothing);

    await tap(tester, find.text('Lakeflix').last);
    await tap(tester, find.text('Paid'));
    expect(paid!.title, 'Lakeflix');
    expect((await tasks.tasks()).every((task) => !task.isDone), isTrue, reason: 'the form was closed, not saved');

    await tap(tester, find.text('Skip this time'));
    expect(findToast('Skipped · next on Sat 16 Jan'), findsOneWidget);
    await tap(tester, find.text('Undo'));
    expect((await tasks.tasks()).firstWhere((task) => task.title == 'Lakeflix').due, day(1));
    await clearToast(tester);

    await tap(tester, find.text('Lakeflix').last);
    await tap(tester, find.text('Skip this time'));
    await clearToast(tester);
    await tap(tester, find.text('Completed'));
    expect(find.text('Skipped today'), findsOneWidget);
  });

  testWidgets('Edit payment: Stop repeating keeps it once, with Undo; Delete is in the header', (tester) async {
    final tasks = await pumpPlanner(tester, seed: (tasks, _) => addPayment(tasks, 0));
    await tap(tester, find.text('Skytel recharge'));
    await tap(tester, find.text('Edit'));
    expect(find.text('Edit payment'), findsOneWidget);
    expect(find.text('Save payment'), findsOneWidget);
    await tap(tester, find.byKey(TaskSheet.stopKey));
    expect(find.text('Edit payment'), findsNothing);
    expect(findToast('Stopped repeating · last one Tue 15 Dec'), findsOneWidget);
    expect((await tasks.tasks()).single.repeat, TaskRepeat.none);
    await tap(tester, find.text('Undo'));
    final back = (await tasks.tasks()).single;
    expect((back.repeat, back.every), (TaskRepeat.days, 84));
    await clearToast(tester);

    await tap(tester, find.text('Edit'));
    await tap(tester, find.byKey(TaskSheet.deleteKey));
    expect(find.text('Payment deleted'), findsOneWidget);
    await tap(tester, find.text('Undo'));
    expect(await tasks.tasks(), hasLength(1));
  });

  group('the Paid moment', () {
    late List<String> felt;

    /// Saves the expense, as the form does.
    PayTask saves() => (context, payment) async {
      final tasks = TasksEngine(database, clock: () => now);
      final ledger = LedgerEngine(database, clock: () => now);
      await ledger.ensureDefaults();
      await ledger.recordExpense(
        id: await tasks.linkExpense(payment.id),
        amountPaise: payment.amountPaise!,
        method: PaymentMethod.cash,
        fundingAccountId: SystemAccounts.cash,
        categoryId: 'category-food',
        occurredAt: now,
      );
      return true;
    };

    setUp(() {
      felt = [];
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments as String);
          return null;
        },
      );
    });

    Future<double> startPaying(WidgetTester tester) async {
      await pumpPlanner(
        tester,
        pay: saves(),
        seed: (tasks, _) async {
          await addPayment(tasks, 0);
          await addPayment(tasks, 0, title: 'Water bill', rupees: 141);
        },
      );
      final height = tester.getSize(find.byType(PaymentRow).first).height;
      expect(find.text('₹1,000 to pay today', findRichText: true), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Paid: Skytel recharge'));
      // The database answers in real time; the moment has not begun.
      for (var i = 0; i < 20 && felt.isEmpty; i++) {
        await tester.pump();
      }
      return height;
    }

    testWidgets('a tick and one light vibration, then the row closes and the amount counts down, in 0.45 s', (
      tester,
    ) async {
      final height = await startPaying(tester);
      expect(felt, ['HapticFeedbackType.lightImpact']);
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(tester.getSize(find.byType(PaymentRow).first).height, height, reason: 'the tick comes first');
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getSize(find.byType(PaymentRow).first).height, inExclusiveRange(0, height));
      expect(find.text('₹1,000 to pay today', findRichText: true), findsNothing);
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pumpAndSettle();
      expect(find.text('Skytel recharge'), findsNothing);
      expect(find.text('₹141 to pay today', findRichText: true), findsOneWidget);
    });

    testWidgets('with reduce motion nothing moves: the tick, then the row and amount change at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final height = await startPaying(tester);
      await tester.pump(const Duration(milliseconds: 270));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(tester.getSize(find.byType(PaymentRow).first).height, height);
      expect(find.text('₹1,000 to pay today', findRichText: true), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pumpAndSettle();
      expect(find.text('Skytel recharge'), findsNothing);
      expect(find.text('₹141 to pay today', findRichText: true), findsOneWidget);
    });
  });

  testWidgets('Notes is still one tap away, and its empty box adds a note', (tester) async {
    await pumpPlanner(tester);
    await tap(tester, find.text('Notes'));
    expect(find.byKey(PlannerScreen.newNoteKey), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);
  });
}
