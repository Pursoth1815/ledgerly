import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/repeat_questions.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/features/tasks/tasks.dart';

import '../support/find_toast.dart';
import '../support/pump_loopd_app.dart';

/// "Repeat?" and the bank's row in the whole app (Phase 12, part 1, PR C,
/// mockups 27 to 27d). Everything is made up.
void main() {
  late LedgerEngine ledger;
  late TasksEngine tasks;
  late CaptureInboxEngine inbox;
  late String primary;
  late DateTime now;
  late DateTime today;

  setUp(() {
    now = DateTime.now();
    today = DateTime(now.year, now.month, now.day);
  });

  DateTime dayAt(int offset) => DateTime(now.year, now.month, now.day + offset);

  /// What the bank says is still to come, [offset] days from today.
  Future<void> tell(String shop, int rupees, int offset) {
    final due = dayAt(offset);
    return inbox.ingest([
      IncomingSms(
        address: 'AX-ICICIT-S',
        body:
            'Payment of INR $rupees.00 towards Merchant $shop to be debited from ICICI Bank Credit Card 7781, as per '
            'Standing Instruction AbCdEf1234, is due by ${due.day}/${due.month}/${due.year}. To cancel, visit the bank.',
        receivedAt: DateTime.now(),
      ),
    ]);
  }

  Future<void> save(String shop, int rupees, int offset) => ledger.recordExpense(
    amountPaise: rupees * 100,
    method: PaymentMethod.upi,
    fundingAccountId: primary,
    categoryId: 'category-bills',
    occurredAt: offset == 0 ? DateTime.now() : dayAt(offset).add(const Duration(hours: 10)),
    merchant: shop,
  );

  /// Every 28 days, so the day of the month does not matter; the last today.
  Future<void> plan(String shop, List<int> rupees) async {
    for (final (i, amount) in rupees.indexed) {
      await save(shop, amount, (i - rupees.length + 1) * 28);
    }
  }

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

  Future<void> tapNow(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<List<Task>> saved() => tasks.tasks();

  testWidgets('Repeat? on Today: Yes adds it, Undo asks again, No is for good and has its Undo', (tester) async {
    await open(tester, () => plan('Lakeflix', [199, 199, 199]));
    final question = find.text('Repeat Lakeflix every 28 days?');
    expect(question, findsOneWidget);
    expect(find.text('₹199 on ${shortDate(dayAt(-56))}, ${shortDate(dayAt(-28))} and today'), findsOneWidget);

    await tapNow(tester, 'Yes');
    expect(findToast('Lakeflix added · next ${weekdayDate(dayAt(28))}'), findsOneWidget);
    expect((await saved()).single.due, dayAt(28));
    expect(question, findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await saved(), isEmpty);
    expect(question, findsOneWidget);

    await tapNow(tester, 'No');
    expect(findToast("Won't ask about Lakeflix again"), findsOneWidget);
    expect(question, findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(question, findsOneWidget);
    await tap(tester, find.text('No'));
    expect(question, findsNothing);
    expect(await saved(), isEmpty);
  });

  testWidgets('one at a time: Was this it? first, then three Repeat? a day', (tester) async {
    await open(tester, () async {
      for (final shop in ['Lakeflix', 'Green Gas', 'Hill Club', 'City Gym']) {
        await plan(shop, [199, 199, 199]);
      }
      await tasks.add(TaskInput(title: 'Skytel', due: today, amountPaise: 85900));
      await save('Skytel', 899, 0);
    });
    final repeat = find.textContaining(RegExp(r'^Repeat .*\?$'));
    expect(find.text('Was this Skytel?'), findsOneWidget);
    expect(repeat, findsNothing);
    await tap(tester, find.text('No'));
    for (var i = 0; i < repeatQuestionsADay; i++) {
      expect(repeat, findsOneWidget, reason: 'question ${i + 1}');
      await tap(tester, find.text('No'));
    }
    expect(repeat, findsNothing);
  });

  testWidgets('an amount that changes: about, in the question and the row', (tester) async {
    await open(tester, () => plan('Green Gas', [210, 900, 225]));
    expect(find.text('Usually about ₹225 · last 3 payments'), findsOneWidget);
    await tap(tester, find.text('Yes'));
    await tap(tester, find.text('Planner'));
    await tap(tester, find.text('Agenda'));
    await tap(tester, find.text('Later'));
    expect(find.text('about ₹225'), findsOneWidget);
    expect(find.text('To pay in the next 30 days'), findsOneWidget);
    expect(find.text('₹225'), findsOneWidget, reason: 'the total has no "about"');
  });

  testWidgets("the bank's row: no Paid; a tap adds it as a payment, and it stays one row", (tester) async {
    await open(tester, () => tell('Lake Play', 640, 0));
    expect(find.text('1 left today'), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);
    expect(find.text('ICICI card'), findsOneWidget);
    expect(find.text('••7781'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Lake Play, ₹640. Due today, from ICICI card ending 7781. Add as a payment'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Paid: Lake Play'), findsNothing);

    await tap(tester, find.text('Lake Play'));
    expect(find.text('New payment'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(TaskSheet.titleKey)).controller!.text, 'Lake Play');
    expect(await saved(), isEmpty, reason: 'nothing is saved by opening it');
    await tap(tester, find.text('Add payment'));
    final added = (await saved()).single;
    expect((added.title, added.amountPaise, added.due), ('Lake Play', 64000, today));
    expect(find.text('1 left today'), findsOneWidget);
    expect(find.text('Lake Play'), findsOneWidget);
    expect(find.text('ICICI card'), findsOneWidget, reason: 'the bank still says which card');
    expect(find.bySemanticsLabel('Paid: Lake Play'), findsOneWidget);
  });

  testWidgets('more than usual shows for this time, and the totals count it once', (tester) async {
    await open(tester, () async {
      await tasks.add(TaskInput(title: 'Lake Play', due: today, repeat: TaskRepeat.monthly, amountPaise: 59000));
      await tell('Lake Play', 640, 0);
    });
    expect(find.text('₹640'), findsOneWidget);
    expect(find.text('₹50 more than usual'), findsOneWidget);
    await tap(tester, find.text('See all'));
    expect(find.text('₹640 to pay today'), findsOneWidget);
    expect((await ledger.spending(today, DateTime(9999))).totalPaise, 0);
  });
}
