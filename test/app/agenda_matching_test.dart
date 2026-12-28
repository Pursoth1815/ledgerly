import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/design_system/components/loopd_card_stack.dart';
import 'package:loopd/design_system/components/loopd_throw.dart';
import 'package:loopd/features/expenses/expenses.dart';

import '../support/find_toast.dart';
import '../support/pump_loopd_app.dart';

/// A detected or typed payment closes its Agenda item in the whole app
/// (Phase 12, part 1, PR B, mockups 26 to 26d). Everything is made up.
void main() {
  late LedgerEngine ledger;
  late TasksEngine tasks;
  late TasksEngine afterwards;
  late CaptureInboxEngine inbox;
  late String primary;
  late DateTime now;
  late DateTime today;
  late DateTime next;

  setUp(() {
    now = DateTime.now();
    today = DateTime(now.year, now.month, now.day);
    next = DateTime(now.year, now.month, now.day + 84);
  });

  /// Added now, or [later] than what was saved before it.
  Future<String> payment(String title, int rupees, {TasksEngine? later}) => (later ?? tasks).add(
    TaskInput(title: title, due: today, repeat: TaskRepeat.days, every: 84, amountPaise: rupees * 100),
  );

  Future<void> detect(String shop, int rupees, {String digits = '2210'}) => inbox.ingest([
    IncomingSms(
      address: 'AD-FEDBNK-S',
      body: 'Rs $rupees.00 debited from A/c XX$digits via UPI to $shop. Ref 40${rupees}77110. Not you? Call us',
      receivedAt: DateTime.now(),
    ),
  ]);

  Future<String> save(String shop, int rupees) => ledger.recordExpense(
    amountPaise: rupees * 100,
    method: PaymentMethod.upi,
    fundingAccountId: primary,
    categoryId: 'category-bills',
    occurredAt: DateTime.now(),
    merchant: shop,
  );

  Future<void> open(WidgetTester tester, Future<void> Function() seed) async {
    // Tall enough for all of Today: its list builds only what is near.
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await pumpLoopdApp(
      tester,
      seed: (AppDatabase db) async {
        ledger = LedgerEngine(db);
        await ledger.ensureDefaults();
        primary = await ledger.addAccount(
          kind: AccountKind.bank,
          name: 'Primary',
          bankName: 'Federal Bank',
          bankCode: 'FEDBNK',
          last4: '2210',
          makeDefault: true,
        );
        tasks = TasksEngine(db);
        afterwards = TasksEngine(db, clock: () => DateTime.now().add(const Duration(minutes: 1)));
        inbox = CaptureInboxEngine(db, ledger);
        await seed();
      },
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 3),
    );
  }

  Future<Task> series(String id) async => (await tasks.task(id))!;
  Future<int> spent() async => (await ledger.spending(today, DateTime(9999))).totalPaise;
  String line(String title) => '$title closed · next ${weekdayDate(next)}';

  testWidgets('Looks Good closes the payment and says so; one Undo takes back both', (tester) async {
    late String id;
    await open(tester, () async {
      id = await payment('Skytel recharge', 859);
      await detect('SKYTEL', 859);
    });
    await tester.ensureVisible(find.byType(LoopdCardStack));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LoopdCardStack));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(LoopdThrow), const Offset(250, 0));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(findToast('Saved ₹859 · ${line('Skytel recharge')}'), findsOneWidget);
    expect((await series(id)).due, next);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await series(id)).due, today);
    expect(await spent(), 0);
    expect(find.byType(LoopdThrow), findsOneWidget);
  });

  testWidgets('Was this it? on Today: Yes closes it, Undo asks again, No keeps it as spending', (tester) async {
    late String id;
    await open(tester, () async {
      id = await payment('Lakeflix', 199);
      await save('Lakeflix', 249);
    });
    final question = find.text('Was this Lakeflix?');
    expect(question, findsOneWidget);
    expect(find.text('₹249 to Lakeflix today, not ₹199'), findsOneWidget);
    await tester.ensureVisible(find.text('Yes'));
    await tester.tap(find.text('Yes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(findToast(line('Lakeflix')), findsOneWidget);
    expect(question, findsNothing);
    expect(((await series(id)).due, (await series(id)).amountPaise), (next, 24900));

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(question, findsOneWidget);
    expect(((await series(id)).due, (await series(id)).amountPaise), (today, 19900));

    await tap(tester, find.text('No'));
    expect(question, findsNothing);
    expect((await series(id)).due, today);
    expect(await spent(), 24900);
  });

  testWidgets('Which one was it? on the Agenda', (tester) async {
    late String home;
    await open(tester, () async {
      await payment('Skytel recharge', 859);
      home = await payment('Skytel, home', 859);
      await save('Skytel', 859);
    });
    await tap(tester, find.text('See all'));
    expect(find.text('Which one was it?'), findsOneWidget);
    expect(find.text('Neither'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Skytel, home').last);
    expect((await series(home)).due, next);
    expect(find.text('Which one was it?'), findsNothing);
  });

  testWidgets('Paid asks about one in Money first; Yes adds nothing', (tester) async {
    late String id;
    await open(tester, () async {
      await save('Skytel', 859);
      id = await payment('Skytel recharge', 859, later: afterwards);
    });
    await tap(tester, find.bySemanticsLabel('Paid: Skytel recharge'));
    expect(find.text('Already paid?'), findsOneWidget);
    expect(find.text('This payment is in Money. Is it Skytel recharge?'), findsOneWidget);
    await tap(tester, find.text('Yes, this one'));
    expect(find.byType(ExpenseSheet), findsNothing);
    expect((await series(id)).due, next);
    expect(await spent(), 85900);
  });

  testWidgets('No, add an expense opens the form', (tester) async {
    await open(tester, () async {
      await save('Skytel', 859);
      await payment('Skytel recharge', 859, later: afterwards);
    });
    await tap(tester, find.bySemanticsLabel('Paid: Skytel recharge'));
    await tap(tester, find.text('No, add an expense'));
    expect(find.byType(ExpenseSheet), findsOneWidget);
  });

  testWidgets('Paid finds one waiting in the Review Inbox, and Yes saves that one', (tester) async {
    late String id;
    await open(tester, () async {
      id = await payment('Skytel recharge', 859);
      await detect('SKYTEL', 859);
    });
    await tap(tester, find.bySemanticsLabel('Paid: Skytel recharge'));
    expect(find.text('This payment is in the Review Inbox. Is it Skytel recharge?'), findsOneWidget);
    await tap(tester, find.text('Yes, this one'));
    expect((await series(id)).due, next);
    expect(await spent(), 85900);
    expect((await inbox.view()).isEmpty, isTrue);
  });

  testWidgets('a typed expense closes a payment too, and the toast says so', (tester) async {
    late String id;
    await open(tester, () async => id = await payment('Skytel recharge', 859));
    showExpenseSheet(
      tester.element(find.byType(Scaffold).last),
      draft: const ExpenseDraft(amountPaise: 85900, merchant: 'Skytel', categoryId: 'category-bills'),
    ).ignore();
    await tester.pumpAndSettle();
    final button = find.text('Save ₹859');
    if (button.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable)).first,
      );
    }
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(findToast('Saved ₹859 · ${line('Skytel recharge')}'), findsOneWidget);
    expect((await series(id)).due, next);
    await tester.pumpAndSettle();
  });
}
