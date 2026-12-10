import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/app/shell/app_shell.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/lending/lending.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/travel/travel.dart';

import '../../support/pump_loopd_app.dart';

void main() {
  Finder tabButton(String label) => find.descendant(of: find.byType(LoopdTabBar), matching: find.text(label));

  testWidgets('opens on Today with the five tabs in order', (tester) async {
    await pumpLoopdApp(tester);

    final labels = tester
        .widgetList<Text>(find.descendant(of: find.byType(LoopdTabBar), matching: find.byType(Text)))
        .map((text) => text.data);
    expect(labels, ['Today', 'Money', 'Travel', 'Planner', 'More']);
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

  testWidgets("the Travel tab lists trips, and the capture sheet's Trip opens the trip sheet (Phase 5)", (
    tester,
  ) async {
    await pumpLoopdApp(tester);
    await tester.tap(tabButton('Travel'));
    await tester.pumpAndSettle();
    expect(find.byType(TravelScreen), findsOneWidget);
    expect(find.text('No upcoming trips'), findsOneWidget);
    await tester.tap(tabButton('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('New Trip'));
    await tester.pumpAndSettle();
    expect(find.text('Or start from'), findsNothing);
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

  testWidgets('the capture button opens the capture sheet on Today, Planner and More', (tester) async {
    await pumpLoopdApp(tester);
    for (final tab in ['Today', 'Planner', 'More']) {
      await tester.tap(tabButton(tab));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CaptureButton));
      await tester.pumpAndSettle();
      expect(find.text('Or start from'), findsOneWidget, reason: tab);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Or start from'), findsNothing);
    }
  });

  testWidgets('on Money and Travel, the capture button adds what the tab holds', (tester) async {
    await pumpLoopdApp(tester);
    Future<void> press(String label) async {
      expect(find.descendant(of: find.byType(CaptureButton), matching: find.bySemanticsLabel(label)), findsOneWidget);
      await tester.tap(find.byType(CaptureButton));
      await tester.pumpAndSettle();
      expect(find.text('Or start from'), findsNothing, reason: label);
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

    await tester.tap(find.bySemanticsLabel('Lending'));
    await tester.pumpAndSettle();
    await press('Lend money');
    expect(find.byType(LendSheet), findsOneWidget);
    await close();

    await tester.tap(tabButton('Travel'));
    await tester.pumpAndSettle();
    await press('Add trip');
    expect(find.byType(TripSheet), findsOneWidget);
  });

  test('which page gets which action', () {
    CaptureTarget at(String path, {bool lending = false}) => CaptureTarget.at(path, lending: lending);
    expect(at('/today'), isA<CaptureAnything>());
    expect(at('/planner'), isA<CaptureAnything>());
    expect(at('/more'), isA<CaptureAnything>());
    expect(at('/review'), isA<CaptureAnything>());
    expect(at('/money'), isA<CaptureExpense>());
    expect(at('/money', lending: true), isA<CaptureLend>());
    expect(at('/money/lending/p-1'), isA<CaptureLend>().having((t) => t.personId, 'person', 'p-1'));
    expect(at('/travel'), isA<CaptureTrip>());
    expect(at('/travel/planned/t-1'), isA<CaptureTrip>());
    expect(at('/moneybox'), isA<CaptureAnything>());
  });

  testWidgets("the capture sheet's Expense shortcut opens the expense form in its place", (tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('New Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Or start from'), findsNothing, reason: 'the capture sheet closes');
    expect(find.text('Add expense'), findsOneWidget);
    expect(find.byKey(ExpenseSheet.formKey), findsOneWidget, reason: 'loaded by the time it is up');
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
      await tester.tap(tabButton('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accounts and cards'));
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

  testWidgets('More shows which build is running', (tester) async {
    await pumpLoopdApp(tester, distribution: Distribution.store);
    await tester.tap(tabButton('More'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Store build'), 200);
    expect(find.text('Store build'), findsOneWidget);
  });
}
