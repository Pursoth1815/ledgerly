import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/review/review.dart';
import 'package:loopd/features/tasks/tasks.dart';

import '../../support/pump_loopd_app.dart';

void main() {
  Future<void> openSheet(WidgetTester tester) async {
    await pumpLoopdApp(tester);
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
  }

  testWidgets('has the input, five shortcuts and three questions', (tester) async {
    await openSheet(tester);
    expect(find.text('Type a payment, a loan, a task or a question.'), findsOneWidget);
    for (final label in ['Expense', 'Lent', 'Trip', 'Note', 'Task']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    for (final question in ['Who owes me?', 'Next trip', 'Spent this month']) {
      expect(find.text(question), findsOneWidget, reason: question);
    }
  });

  testWidgets('Note and Task open their sheets (Phase 7, part 4)', (tester) async {
    await openSheet(tester);
    await tester.tap(find.bySemanticsLabel('New Note'));
    await tester.pumpAndSettle();
    expect(find.text('Add anything'), findsNothing);
    expect(find.byType(NoteSheet), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('New Task'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskSheet), findsOneWidget);
  });

  testWidgets('Paste a bank message closes it and opens the paste sheet', (tester) async {
    await openSheet(tester);
    await tester.tap(find.bySemanticsLabel('Paste a bank message'));
    await tester.pumpAndSettle();
    expect(find.text('Add anything'), findsNothing);
    expect(find.byType(PasteSheet), findsOneWidget);
    expect(find.text('Paste one whole message here'), findsOneWidget);
  });

  testWidgets('typing works, though nothing is understood until Phase 10', (tester) async {
    await openSheet(tester);
    await tester.enterText(find.byType(TextField), 'spent 250 on lunch');
    expect(find.text('spent 250 on lunch'), findsOneWidget);
  });
}
