import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/app/shell/app_shell.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/capture_inbox/bank_mailboxes.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/components/loopd_edge_glow.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/lending/lending.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/tickets/tickets.dart';

import '../../support/fake_usage_platform.dart';
import '../../support/pump_loopd_app.dart';

void main() {
  Finder tabButton(String label) => find.descendant(of: find.byType(LoopdTabBar), matching: find.text(label));

  testWidgets('opens on Today with the four tabs in order', (tester) async {
    await pumpLoopdApp(tester);

    final labels = tester
        .widgetList<Text>(find.descendant(of: find.byType(LoopdTabBar), matching: find.byType(Text)))
        .map((text) => text.data);
    expect(labels, ['Today', 'Money', 'Tickets', 'Planner']);
    expect(find.text('All clear'), findsOneWidget);
  });

  testWidgets('the active tab is bright and bold, the others muted, as in the mockups', (tester) async {
    await pumpLoopdApp(tester);
    TextStyle labelStyle(String label) => tester.widget<Text>(tabButton(label)).style!;

    expect(labelStyle('Today').fontWeight, FontWeight.w700);
    expect(labelStyle('Today').color, LoopdColors.dark.textPrimary);
    expect(labelStyle('Money').color, LoopdColors.dark.textMuted);

    await tester.tap(tabButton('Money'));
    await tester.pumpAndSettle();
    expect(labelStyle('Money').fontWeight, FontWeight.w700);
    expect(labelStyle('Today').color, LoopdColors.dark.textMuted);
  });

  testWidgets('the Planner tab shows Notes (Phase 7)', (tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(tabButton('Planner'));
    await tester.pumpAndSettle();
    expect(find.byType(PlannerScreen), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets("the Tickets tab lists trips, and the capture sheet's Trip opens the trip sheet (Phase 5)", (
    tester,
  ) async {
    await pumpLoopdApp(tester);
    await tester.tap(tabButton('Tickets'));
    await tester.pumpAndSettle();
    expect(find.byType(TicketsScreen), findsOneWidget);
    expect(find.text('No upcoming trips'), findsOneWidget);
    await tester.tap(tabButton('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('New Trip'));
    await tester.pumpAndSettle();
    expect(find.text('Or type a payment, a loan, a task or a question.'), findsNothing);
    expect(find.byType(TripSheet), findsOneWidget);
  });

  testWidgets('the Money tab shows spending (Phase 2)', (tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(tabButton('Money'));
    await tester.pumpAndSettle();
    expect(find.byType(MoneyScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Nothing spent in this period.'),
      200,
      scrollable: find.descendant(of: find.byType(MoneyScreen), matching: find.byType(Scrollable)).first,
    );
    expect(find.text('Nothing spent in this period.'), findsOneWidget);
  });

  testWidgets('the capture button opens the capture sheet on Today', (tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(find.byType(CaptureButton));
    await tester.pumpAndSettle();
    expect(find.text('Or type a payment, a loan, a task or a question.'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Or type a payment, a loan, a task or a question.'), findsNothing);
  });

  testWidgets('on Money and Travel, the capture button adds what the tab holds', (tester) async {
    await pumpLoopdApp(tester);
    Future<void> press(String label) async {
      expect(find.descendant(of: find.byType(CaptureButton), matching: find.bySemanticsLabel(label)), findsOneWidget);
      await tester.tap(find.byType(CaptureButton));
      await tester.pumpAndSettle();
      expect(find.text('Or type a payment, a loan, a task or a question.'), findsNothing, reason: label);
    }

    Future<void> close() async {
      await tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
      await tester.pumpAndSettle();
    }

    await tester.tap(tabButton('Money'));
    await tester.pumpAndSettle();
    await press('Add expense');
    expect(find.byKey(ExpenseSheet.formKey), findsOneWidget);
    await close();

    await tester.tap(find.bySemanticsLabel('Dues'));
    await tester.pumpAndSettle();
    await press('Lend money');
    expect(find.byType(LendSheet), findsOneWidget);
    await close();

    await tester.tap(tabButton('Tickets'));
    await tester.pumpAndSettle();
    await press('Add trip');
    expect(find.byType(TripSheet), findsOneWidget);
    await close();
    // On the Planner: a note on Notes, a task on Tasks (owner, 12 Dec 2026).
    await tester.tap(tabButton('Planner'));
    await tester.pumpAndSettle();
    await press('New note');
    expect(find.byType(NoteSheet), findsOneWidget);
  });

  test('which page gets which action', () {
    CaptureTarget at(String path, {bool lending = false, bool tasks = false}) =>
        CaptureTarget.at(path, lending: lending, tasks: tasks);
    expect(at('/today'), isA<CaptureAnything>());
    // The Planner adds what its switch shows (owner, 12 Dec 2026).
    expect(at('/planner'), isA<CaptureNote>());
    expect(at('/planner', tasks: true), isA<CaptureTask>());
    expect(at('/today/more'), isA<CaptureAnything>());
    expect(at('/review'), isA<CaptureAnything>());
    expect(at('/money'), isA<CaptureExpense>());
    expect(at('/money', lending: true), isA<CaptureLend>());
    expect(at('/money/lending/p-1'), isA<CaptureLend>().having((t) => t.personId, 'person', 'p-1'));
    expect(at('/tickets'), isA<CaptureTrip>());
    expect(at('/tickets/planned/t-1'), isA<CaptureTrip>());
    expect(at('/moneybox'), isA<CaptureAnything>());
  });

  // Owner, 12 Dec 2026: a tab left on Tasks, Completed was still there on
  // coming back. It starts afresh, reset while it was hidden.
  testWidgets('a tab left starts afresh when you come back', (tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(tabButton('Planner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Completed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tick a task to see it in Completed'), findsOneWidget);
    await tester.tap(tabButton('Today'));
    await tester.pumpAndSettle();
    await tester.tap(tabButton('Planner'));
    await tester.pumpAndSettle();
    expect(find.byKey(PlannerScreen.newNoteKey), findsOneWidget, reason: 'back on Notes');
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tick a task to see it in Completed'), findsNothing, reason: 'back on Today');
  });

  // Owner, 12 Dec 2026: on Today, a light runs along the bottom while new
  // payments are fetched from the bank emails, in place of shimmers.
  testWidgets('the edge glow shows on Today while bank emails are fetched, and nowhere else', (tester) async {
    await pumpLoopdApp(tester);
    bool glowing() => tester.widget<LoopdEdgeGlow>(find.byType(LoopdEdgeGlow)).on;
    expect(glowing(), isFalse);
    ProviderScope.containerOf(tester.element(find.byType(AppShell))).read(mailCheckingProvider.notifier).set(on: true);
    await tester.pumpAndSettle();
    expect(glowing(), isTrue);
    await tester.tap(tabButton('Money'));
    await tester.pumpAndSettle();
    expect(glowing(), isFalse);
    await tester.tap(tabButton('Today'));
    await tester.pumpAndSettle();
    expect(glowing(), isTrue);
    ProviderScope.containerOf(tester.element(find.byType(AppShell))).read(mailCheckingProvider.notifier).set(on: false);
    await tester.pumpAndSettle();
    expect(glowing(), isFalse);
  });

  // Owner, 12 Dec 2026: on Bus, the round button adds a bus ticket.
  testWidgets('on Travel, the round button starts the trip on the kind showing', (tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(tabButton('Tickets'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bus'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add trip'));
    await tester.pumpAndSettle();
    expect(find.byType(TripSheet), findsOneWidget);
    expect(find.text('Bus stand'), findsWidgets, reason: 'the sheet starts on Bus');
    expect(find.text('Station code'), findsNothing);
  });

  testWidgets("the capture sheet's Expense shortcut opens the expense form in its place", (tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('New Expense'));
    await tester.pumpAndSettle();
    expect(
      find.text('Or type a payment, a loan, a task or a question.'),
      findsNothing,
      reason: 'the capture sheet closes',
    );
    expect(find.text('Add expense'), findsOneWidget);
    expect(find.byKey(ExpenseSheet.formKey), findsOneWidget, reason: 'loaded by the time it is up');
    // The form is a lazy list, and the account row is below the Split card.
    await tester.scrollUntilVisible(
      find.text('No bank accounts yet. UPI is paid from one.'),
      200,
      scrollable: find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable)).first,
    );
    expect(find.text('No bank accounts yet. UPI is paid from one.'), findsOneWidget);

    await tester.ensureVisible(find.text('+ Add bank account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Add bank account'));
    await tester.pumpAndSettle();
    expect(find.text('Add bank account'), findsWidgets, reason: 'the Add sheet opens on top');
  });

  group('the capture button steps aside while a sheet is open', () {
    Finder tappableButton() => find.byType(CaptureButton).hitTestable();

    testWidgets('the capture sheet itself, opened from the root', (tester) async {
      await pumpLoopdApp(tester);
      expect(tappableButton(), findsOneWidget);
      await tester.tap(tappableButton());
      await tester.pumpAndSettle();
      expect(tappableButton(), findsNothing);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(tappableButton(), findsOneWidget);
    });

    testWidgets('sheets opened inside a tab, and sheets on top of them', (tester) async {
      await pumpLoopdApp(tester);
      await tester.tap(tabButton('Money'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Accounts and cards'));
      await tester.pumpAndSettle();
      expect(tappableButton(), findsNothing, reason: 'Accounts and cards is a sheet');

      for (final opener in ['Add account or card']) {
        await tester.tap(find.bySemanticsLabel(opener));
        await tester.pumpAndSettle();
        expect(tappableButton(), findsNothing, reason: opener);
        await tester.tap(find.bySemanticsLabel('Close').last);
        await tester.pumpAndSettle();
        expect(tappableButton(), findsNothing, reason: '$opener closed, Accounts and cards still open');
      }
      await tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
      await tester.pumpAndSettle();
      expect(tappableButton(), findsOneWidget, reason: 'every sheet closed');
    });
  });

  testWidgets('More opens over Today with no bar, and back returns (owner, 1 Jan 2027)', (tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    expect(find.text('Accounts and cards'), findsOneWidget);
    expect(find.byType(LoopdTabBar).hitTestable(), findsNothing);
    expect(find.byType(CaptureButton).hitTestable(), findsNothing);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Accounts and cards'), findsNothing);
    expect(find.text('All clear'), findsOneWidget);
  });

  testWidgets('the bar folds on the way down a page, and comes back on the way up', (tester) async {
    await pumpLoopdApp(tester, usage: FakeUsagePlatform());
    double high() =>
        tester.getSize(find.ancestor(of: tabButton('Today'), matching: find.byType(BackdropFilter))).height;
    final page = find.textContaining('All clear');
    expect(high(), 72);
    await tester.drag(page, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(high(), 56);
    await tester.dragFrom(const Offset(200, 300), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(high(), 72);
    // Another page starts with the whole bar.
    await tester.dragFrom(const Offset(200, 300), const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(high(), 56);
    await tester.tapAt(tester.getCenter(find.bySemanticsLabel('Money')));
    await tester.pumpAndSettle();
    expect(high(), 72);
  });

  testWidgets('More shows which build is running', (tester) async {
    await pumpLoopdApp(tester, distribution: Distribution.store);
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Store build'), 200);
    expect(find.text('Store build'), findsOneWidget);
  });

  testWidgets('Spending trends opens over the tabs, with no tab bar (owner, 19 Dec 2026)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await pumpLoopdApp(
      tester,
      seed: (database) async {
        final ledger = LedgerEngine(database);
        await ledger.ensureDefaults();
        await ledger.recordExpense(
          amountPaise: 23500,
          method: PaymentMethod.cash,
          fundingAccountId: SystemAccounts.cash,
          categoryId: 'category-food',
          occurredAt: DateTime.now(),
        );
      },
    );
    await tester.tap(tabButton('Money'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spending trends'));
    await tester.pumpAndSettle();
    expect(find.byType(SpendingTrendsPage), findsOneWidget);
    expect(find.byType(LoopdTabBar).hitTestable(), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SpendingTrendsPage), findsNothing);
    expect(find.byType(LoopdTabBar).hitTestable(), findsOneWidget);
  });
}
