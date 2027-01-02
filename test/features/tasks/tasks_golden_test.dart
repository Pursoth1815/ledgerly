@Tags(['golden'])
library;

import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/paid_expenses.dart';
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

  /// The payments of mockups 25 to 25g, paid once before, so they have their
  /// category's icon; Skytel is new and shows a plain ₹. [late]: two not seen.
  Future<void> payments(TasksEngine tasks, {required bool late}) async {
    Future<void> add(
      String title,
      int rupees,
      DateTime due, {
      TaskRepeat repeat = TaskRepeat.monthly,
      int every = 1,
      String? category,
    }) async {
      final id = await tasks.add(
        TaskInput(
          title: title,
          due: category == null ? due : DateTime(due.year, due.month - every, due.day),
          repeat: repeat,
          every: every,
          amountPaise: rupees * 100,
        ),
      );
      if (category != null) {
        final paid = await tasks.pay(id, paidOn: due, categoryId: category);
        await tasks.delete(paid.copyId!);
      }
    }

    final month = late ? 11 : 12;
    await add('Skytel recharge', 859, day(0), repeat: TaskRepeat.days, every: 84);
    await add('Lakeflix', 199, day(1), category: 'category-subscriptions');
    await add('Rent', 12000, DateTime(2026, 12, 1), category: 'category-rent');
    await add('APY', 210, DateTime(2026, 12, 5), category: 'category-investments');
    await add('Lake Fund SIP', 1750, DateTime(2026, month, 11), category: 'category-investments');
    await add(
      'Health premium',
      1140,
      late ? day(-1) : DateTime(2027, 2, 14),
      repeat: TaskRepeat.months,
      every: 3,
      category: 'category-insurance',
    );
  }

  Future<void> seed(TasksEngine tasks, TravelEngine travel, {required bool late}) async {
    await tasks.add(TaskInput(title: 'Return library book', due: day(-1)));
    await tasks.add(TaskInput(title: 'Call electrician', due: day(0), minute: 18 * 60, remind: TaskRemind.atTime));
    await tasks.add(TaskInput(title: 'Renew bike insurance', due: day(0)));
    final water = await tasks.add(TaskInput(title: 'Water the plants', due: day(0), repeat: TaskRepeat.daily));
    await tasks.tick(water);
    await tasks.add(
      TaskInput(title: 'Pack for the Trichy trip', due: day(1), minute: 20 * 60, remind: TaskRemind.tenMinutes),
    );
    await tasks.add(TaskInput(title: 'Dentist check-up', due: DateTime(2026, 11, 26), minute: 17 * 60 + 30));
    await payments(tasks, late: late);
    await travel.add(
      TripInput(kind: TripKind.train, planned: true, from: 'Chennai', to: 'Coimbatore', date: day(12), bookBy: day(5)),
    );
  }

  Future<void> pump(
    WidgetTester tester,
    Brightness brightness,
    Widget Function() home, {
    bool seeded = true,
    bool late = false,
    Future<void> Function(LedgerEngine ledger, TasksEngine tasks)? spend,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final tasks = TasksEngine(database, clock: () => now);
    final travel = TravelEngine(database, clock: () => now);
    final ledger = LedgerEngine(database, clock: () => now);
    await ledger.ensureDefaults();
    if (seeded) await seed(tasks, travel, late: late);
    await spend?.call(ledger, tasks);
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
    tasks: TasksView(clock: () => now, onPay: (_, _) async => false),
    clock: () => now,
  );

  Future<void> openTasks(WidgetTester tester) async {
    await tester.tap(find.text('Agenda'));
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
      await tester.tap(find.text('Later'));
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

    for (final late in [false, true]) {
      testWidgets('Today card${late ? ', not seen yet' : ''}, $name', (tester) async {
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
                  child: TodayTasksCard(onOpenAll: (_) {}, onPay: (_, _) async => false, clock: () => now),
                ),
              ),
            ),
          ),
          late: late,
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/today_tasks_${late ? 'late_' : ''}$name.png'),
        );
      });
    }

    testWidgets('Agenda, not seen yet, $name', (tester) async {
      await pump(tester, brightness, planner, late: true);
      await openTasks(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_not_seen_$name.png'));
    });

    // Matching a payment (group 26, Phase 12, part 1, PR B).
    Future<void> spent(LedgerEngine ledger, String shop, int rupees) => ledger.recordExpense(
      amountPaise: rupees * 100,
      method: PaymentMethod.cash,
      fundingAccountId: SystemAccounts.cash,
      categoryId: 'category-bills',
      occurredAt: DateTime(2026, 11, 15, 9),
      merchant: shop,
    );

    testWidgets('Was this it? on Today (26b), $name', (tester) async {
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
                child: TodayTasksCard(onOpenAll: (_) {}, onPay: (_, _) async => false, clock: () => now),
              ),
            ),
          ),
        ),
        spend: (ledger, _) => spent(ledger, 'Lakeflix', 249),
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_tasks_ask_$name.png'));
    });

    testWidgets('Which one was it? in the Agenda (26c), $name', (tester) async {
      await pump(
        tester,
        brightness,
        planner,
        spend: (ledger, tasks) async {
          await tasks.add(TaskInput(title: 'Skytel, home', due: day(0), amountPaise: 85900));
          await spent(ledger, 'Skytel', 859);
        },
      );
      await openTasks(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_which_$name.png'));
    });

    testWidgets('Already paid? (26d), $name', (tester) async {
      await pump(tester, brightness, planner);
      await openTasks(tester);
      showAlreadyPaidSheet(
        tester.element(find.byType(PlannerScreen)),
        payment: 'Skytel recharge',
        now: now,
        found: AlreadyPaid(
          name: 'Skytel',
          paise: 85900,
          at: DateTime(2026, 11, 15, 9, 12),
          category: const LedgerCategory(id: 'category-bills', name: 'Bills', colour: 5, icon: 'bill'),
          inInbox: false,
        ),
      ).ignore();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/already_paid_$name.png'));
    });

    // "Repeat?" and the bank's row (group 27, Phase 12, part 1, PR C).
    Future<void> regular(LedgerEngine ledger, String shop, List<(DateTime, int)> paid) async {
      for (final (day, rupees) in paid) {
        await ledger.recordExpense(
          amountPaise: rupees * 100,
          method: PaymentMethod.cash,
          fundingAccountId: SystemAccounts.cash,
          categoryId: 'category-bills',
          occurredAt: day.add(const Duration(hours: 8)),
          merchant: shop,
        );
      }
    }

    Widget todayCard() => Builder(
      builder: (context) => Scaffold(
        backgroundColor: context.colors.background,
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topCenter,
            child: TodayTasksCard(onOpenAll: (_) {}, onPay: (_, _) async => false, clock: () => now),
          ),
        ),
      ),
    );

    testWidgets('Later, one paid early and more than fit (44b), $name', (tester) async {
      await pump(
        tester,
        brightness,
        planner,
        seeded: false,
        spend: (_, tasks) async {
          await payments(tasks, late: false);
          final next = (await tasks.tasks()).firstWhere((task) => task.title == 'Lakeflix');
          await tasks.pay(next.id, paidOn: day(0), categoryId: 'category-subscriptions', expenseId: 'e1');
        },
      );
      await openTasks(tester);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('4 payments left, ₹199 paid'), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_later_paid_$name.png'));
    });

    testWidgets('Later, all paid (44c), $name', (tester) async {
      await pump(
        tester,
        brightness,
        planner,
        seeded: false,
        spend: (_, tasks) async {
          for (final (title, rupees, due) in [('Lakenet', 859, 4), ('Lakeflix', 199, 8), ('Rent', 12000, 16)]) {
            final id = await tasks.add(TaskInput(title: title, due: day(due), amountPaise: rupees * 100));
            await tasks.pay(id, paidOn: day(0), categoryId: 'category-bills', expenseId: 'e-$title');
          }
        },
      );
      await openTasks(tester);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('All paid'), findsOneWidget);
      expect(find.text('₹13,058 paid, nothing left'), findsOneWidget);
      expect(find.text('Nothing coming up. Tap here to add a task.'), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_later_all_paid_$name.png'));
    });

    testWidgets('Repeat? on Today (27), $name', (tester) async {
      await pump(
        tester,
        brightness,
        todayCard,
        seeded: false,
        spend: (ledger, tasks) async {
          await tasks.add(TaskInput(title: 'Call electrician', due: day(0), minute: 18 * 60));
          await regular(ledger, 'Skytel', [(DateTime(2026, 8, 23), 859), (day(0), 859)]);
        },
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_repeat_$name.png'));
    });

    testWidgets('Repeat? in the Agenda, the amount changes (27b), $name', (tester) async {
      await pump(
        tester,
        brightness,
        planner,
        spend: (ledger, _) =>
            regular(ledger, 'Green Gas', [(DateTime(2026, 9, 14), 210), (DateTime(2026, 10, 15), 235), (day(0), 225)]),
      );
      await openTasks(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_repeat_usual_$name.png'));
    });

    Future<void> told(TasksEngine tasks, String shop, int rupees, DateTime due) => tasks.noteBankDebit(
      name: shop,
      amountPaise: rupees * 100,
      due: due,
      toldAt: now,
      cardCode: 'ICICIT',
      cardLast4: '7781',
    );

    testWidgets('From your bank, in Later (27c), $name', (tester) async {
      await pump(
        tester,
        brightness,
        planner,
        spend: (ledger, tasks) async {
          await regular(ledger, 'Green Gas', [
            (DateTime(2026, 9, 14), 210),
            (DateTime(2026, 10, 14), 235),
            (DateTime(2026, 11, 14), 225),
          ]);
          final question = await PaidExpenses(tasks, ledger).repeatQuestion(day(0));
          await tasks.addRepeat(question!);
          await told(tasks, 'Lakeflix', 249, day(1));
          await told(tasks, 'Lake Play', 640, day(3));
          await told(tasks, 'APY', 190, DateTime(2026, 12, 5));
        },
      );
      await openTasks(tester);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tasks_bank_later_$name.png'));
    });

    testWidgets('Today after Paid (45), $name', (tester) async {
      await pump(
        tester,
        brightness,
        todayCard,
        seeded: false,
        spend: (_, tasks) async {
          await tasks.add(TaskInput(title: 'Call the plumber', due: day(0), minute: 18 * 60));
          await tasks.add(TaskInput(title: 'Return library book', due: day(-1)));
          await tasks.add(TaskInput(title: 'Lakenet', due: day(0), repeat: TaskRepeat.monthly, amountPaise: 85900));
          final id = (await tasks.tasks()).singleWhere((task) => task.isPayment).id;
          await tasks.pay(id, paidOn: now, categoryId: 'category-bills', expenseId: 'e1');
        },
      );
      expect(find.text('2 left today'), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_paid_$name.png'));
    });

    testWidgets('From your bank, on Today (27d), $name', (tester) async {
      await pump(
        tester,
        brightness,
        todayCard,
        seeded: false,
        spend: (_, tasks) async {
          await tasks.add(TaskInput(title: 'Call electrician', due: day(0), minute: 18 * 60));
          await tasks.add(TaskInput(title: 'Lakeflix', due: day(1), repeat: TaskRepeat.monthly, amountPaise: 19900));
          await told(tasks, 'Lake Play', 640, day(0));
          await told(tasks, 'Lakeflix', 249, day(1));
        },
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_bank_$name.png'));
    });

    testWidgets('What paid it last, on Today (47b), $name', (tester) async {
      await pump(
        tester,
        brightness,
        todayCard,
        seeded: false,
        spend: (ledger, tasks) async {
          final kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', last4: '4417');
          final bank = await ledger.addAccount(
            kind: AccountKind.bank,
            name: 'Federal Primary for the house',
            last4: '208',
          );
          for (final (shop, account, method) in [
            ('Lakenet', kiwi, PaymentMethod.creditCard),
            ('Lake Insurance', bank, PaymentMethod.upi),
          ]) {
            await ledger.recordExpense(
              amountPaise: 85900,
              method: method,
              fundingAccountId: account,
              categoryId: 'category-bills',
              occurredAt: now.subtract(const Duration(days: 30)),
              merchant: shop,
            );
            await tasks.add(TaskInput(title: shop, due: day(0), repeat: TaskRepeat.monthly, amountPaise: 85900));
          }
          await tasks.add(TaskInput(title: 'Call the plumber', due: day(0), minute: 18 * 60));
        },
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_paid_from_$name.png'));
    });

    testWidgets('A payment tapped in Later, $name', (tester) async {
      await pump(tester, brightness, planner);
      await openTasks(tester);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lakeflix').last);
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/payment_tapped_$name.png'));
    });

    testWidgets('New payment, $name', (tester) async {
      await pump(tester, brightness, planner, seeded: false);
      unawaited(showTaskSheet(tester.element(find.byType(PlannerScreen)), clock: () => now));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(TaskSheet.titleKey), 'Skytel recharge');
      await tester.enterText(find.byKey(TaskSheet.amountKey), '859');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(TaskSheet.everyKey), '84');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/payment_new_$name.png'));
    });

    testWidgets('Edit payment, $name', (tester) async {
      await pump(tester, brightness, planner, late: true);
      await openTasks(tester);
      await tester.tap(find.text('Health premium'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/payment_edit_$name.png'));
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
