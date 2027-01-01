import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/features/capture/domain/capture_reading.dart';
import 'package:loopd/features/capture/presentation/decide_deck.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/lending/lending.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/review/review.dart';
import 'package:loopd/features/tasks/tasks.dart';

import '../../support/pump_loopd_app.dart';

/// The capture sheet (mockups 12 and 12e) with the offline assistant's
/// rules (Phase 10, part 1). Made-up names, accounts and amounts.
void main() {
  Future<AppDatabase> openSheet(
    WidgetTester tester, {
    Future<void> Function(LedgerEngine ledger)? seed,
    Random? random,
  }) async {
    final database = await pumpLoopdApp(
      tester,
      random: random,
      seed: seed == null
          ? null
          : (database) async {
              final ledger = LedgerEngine(database);
              await ledger.ensureDefaults();
              await seed(ledger);
            },
    );
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    return database;
  }

  Future<void> wallet(LedgerEngine ledger) async {
    await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Federal Primary',
      bankName: 'Federal Bank',
      last4: '208',
      makeDefault: true,
    );
    await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi card', bankName: 'YES Bank', last4: '7781');
  }

  Future<void> type(WidgetTester tester, String line) async {
    await tester.enterText(find.byType(TextField), line);
    await tester.pumpAndSettle();
  }

  /// The button inside the line, by what a screen reader says.
  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
  }

  /// The button inside the line is grey: there is nothing to open.
  void expectNoDraft({String? reason}) => expect(find.bySemanticsLabel('Add'), findsOneWidget, reason: reason);

  String fieldText(WidgetTester tester, Key key) => tester
      .widget<EditableText>(find.descendant(of: find.byKey(key), matching: find.byType(EditableText)).first)
      .controller
      .text;

  testWidgets('has six tiles and the line at the bottom, and no Ask rows (round 44)', (tester) async {
    await openSheet(tester);
    expect(find.text('Or type a payment, a loan, a task or a question.'), findsOneWidget);
    for (final (label, hint) in [
      ('Expense', 'UPI, card, cash'),
      ('Lent', 'Money you gave'),
      ('Trip', 'Ticket or plan'),
      ('Note', 'Text or a list'),
      ('Task', 'With a reminder'),
      ('Paste', 'Bank message'),
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
      expect(find.text(hint), findsOneWidget, reason: hint);
    }
    expect(
      tester.getTopLeft(find.byType(TextField)).dy,
      greaterThan(tester.getTopLeft(find.text('Paste')).dy),
      reason: 'the line is below the tiles',
    );
    // The Ask rows were taken out (owner, 19 Dec 2026); a question is typed.
    expect(find.text('Ask'), findsNothing);
    expect(find.text('Who owes me?'), findsNothing);
    expectNoDraft(reason: 'nothing to open until a line is understood');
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

  testWidgets('an expense shows its chips and opens Add expense filled in, saved only there', (tester) async {
    final database = await openSheet(tester, seed: wallet);
    await type(tester, 'spent 250 on lunch');
    for (final chip in ['Amount ₹250', 'Category Food', 'Paid with UPI', 'From Federal Primary']) {
      expect(find.bySemanticsLabel(chip), findsOneWidget, reason: chip);
    }
    await type(tester, 'spent 250 on lunch kiwi');
    expect(find.bySemanticsLabel('Paid with Credit Card'), findsOneWidget);
    expect(find.bySemanticsLabel('From Kiwi card'), findsOneWidget);
    expect(find.text('Add ₹250'), findsOneWidget, reason: 'the short label inside the line');

    await press(tester, 'Add expense · ₹250');
    expect(find.text('Add anything'), findsNothing);
    expect(find.byType(ExpenseSheet), findsOneWidget);
    expect(fieldText(tester, ExpenseSheet.amountFieldKey), '250');
    expect(fieldText(tester, ExpenseSheet.noteFieldKey), 'Lunch');
    final expenses = await LedgerEngine(database).watchSpending(DateTime(2000), DateTime(2100)).first;
    expect(expenses.entries, isEmpty, reason: 'nothing is saved from the line itself');
  });

  testWidgets('a day and who was paid go into Add expense (owner, 19 Dec 2026)', (tester) async {
    await openSheet(tester, seed: wallet);
    await type(tester, 'spent 305 on Swiggy yesterday to Swiggy');
    for (final chip in ['Amount ₹305', 'Category Food', 'To Swiggy', 'Date Yesterday']) {
      expect(find.bySemanticsLabel(chip), findsOneWidget, reason: chip);
    }
    await press(tester, 'Add expense · ₹305');
    expect(find.byType(ExpenseSheet), findsOneWidget);
    expect(fieldText(tester, ExpenseSheet.merchantFieldKey), 'Swiggy');
    expect(fieldText(tester, ExpenseSheet.noteFieldKey), isEmpty, reason: 'the shop is not said twice');
    expect(
      find.textContaining('Yesterday, 10:00'),
      findsOneWidget,
      reason: 'a past day with no time (owner, 1 Jan 2027)',
    );
  });

  testWidgets('a loan said in Tamil opens the lend sheet with the friend, day and time', (tester) async {
    await openSheet(
      tester,
      seed: (ledger) async {
        await wallet(ledger);
        await _lend(ledger, 'Arun', 3500);
      },
    );
    await type(tester, 'நேத்து அருணுக்கு 5000 ரூபாய் கடன் கொடுத்தேன்');
    for (final chip in ['Amount ₹5,000', 'Friend Arun', 'Date Yesterday']) {
      expect(find.bySemanticsLabel(chip), findsOneWidget, reason: chip);
    }
    await press(tester, 'Record loan · ₹5,000');
    expect(find.byType(LendSheet), findsOneWidget);
    expect(find.textContaining('Yesterday, 10:00'), findsOneWidget);
  });

  testWidgets('an emptied line greys the button again', (tester) async {
    await openSheet(tester);
    await type(tester, 'note buy bulbs');
    expect(find.bySemanticsLabel('Note buy bulbs'), findsOneWidget);
    expect(find.text('Save note'), findsOneWidget);
    await type(tester, '');
    expect(find.text('Or type a payment, a loan, a task or a question.'), findsOneWidget);
    expectNoDraft();
  });

  testWidgets('a loan opens the lend sheet with the friend, amount and what for', (tester) async {
    await openSheet(tester, seed: wallet);
    await type(tester, 'lent 5000 to Arun for bike repair');
    expect(find.bySemanticsLabel('Amount ₹5,000'), findsOneWidget);
    expect(find.bySemanticsLabel('Friend Arun'), findsOneWidget);
    expect(find.bySemanticsLabel('For Bike repair'), findsOneWidget);
    await press(tester, 'Record loan · ₹5,000');
    expect(find.byType(LendSheet), findsOneWidget);
    expect(fieldText(tester, LendSheet.amountKey), '5,000');
    expect(fieldText(tester, LendSheet.aboutKey), 'Bike repair');
    expect(find.text('Arun'), findsWidgets);
    expect(find.text('Save loan ₹5,000'), findsOneWidget);
  });

  testWidgets('money back from a friend opens Mark received, oldest loan first', (tester) async {
    await openSheet(
      tester,
      seed: (ledger) async {
        await wallet(ledger);
        final federal = (await ledger.accounts(AccountKind.bank)).single.id;
        await ledger.recordLoan(
          person: 'Arun',
          amountPaise: 350000,
          fromAccountId: federal,
          occurredAt: DateTime(2026, 11, 2),
        );
      },
    );
    await type(tester, 'Arun paid 2000');
    expect(find.bySemanticsLabel('Into Federal Primary'), findsOneWidget);
    expect(find.text('Arun owes ₹3,500. After this, ₹1,500 is left. The oldest loan is paid first.'), findsOneWidget);
    await type(tester, 'Arun paid 9000');
    expect(find.text('Arun owes only ₹3,500, so that much is received and nothing is left.'), findsOneWidget);
    await press(tester, 'Mark received · ₹3,500');
    expect(find.byType(LendSheet), findsOneWidget);
    expect(fieldText(tester, LendSheet.amountKey), '3,500');
    expect(find.text('Save repayment ₹3,500'), findsOneWidget);
  });

  testWidgets('money back from someone who owes nothing has no button', (tester) async {
    await openSheet(tester, seed: wallet);
    await type(tester, 'Ravi paid 450');
    expect(
      find.text('Ravi owes you nothing in Dues. To record money you gave, type “lent 450 to Ravi”.'),
      findsOneWidget,
    );
    expectNoDraft();
  });

  testWidgets('a task opens Add task with its title, day and time', (tester) async {
    await openSheet(tester);
    await type(tester, 'task call electrician tomorrow 6pm');
    expect(find.bySemanticsLabel('Due Tomorrow'), findsOneWidget);
    expect(find.bySemanticsLabel('Time 18:00'), findsOneWidget);
    await press(tester, 'Add task');
    expect(find.byType(TaskSheet), findsOneWidget);
    expect(fieldText(tester, TaskSheet.titleKey), 'Call electrician');
    expect(find.text('18:00 ›'), findsOneWidget);
    expect(find.text('Tomorrow'), findsWidgets);
  });

  testWidgets('a note opens New note with the words as typed', (tester) async {
    await openSheet(tester);
    await type(tester, 'note Gate code is 4471');
    await press(tester, 'Save note');
    expect(find.byType(NoteSheet), findsOneWidget);
    expect(find.text('Gate code is 4471'), findsOneWidget);
  });

  testWidgets('a question is answered in place, with no button (Phase 10, part 2)', (tester) async {
    await openSheet(tester, seed: (ledger) async => _lend(ledger, 'Arun', 3500));
    await type(tester, 'who owes me');
    expect(find.text('₹3,500 with 1 friend'), findsOneWidget);
    expect(find.text('Arun ₹3,500'), findsOneWidget);
    expect(find.text('Or type a payment, a loan, a task or a question.'), findsNothing);
    expectNoDraft(reason: 'an answer creates nothing');
  });

  testWidgets('a summary lists its rows', (tester) async {
    await openSheet(
      tester,
      seed: (ledger) async {
        await _lend(ledger, 'Arun', 3500);
        await _lend(ledger, 'Divya', 700);
      },
    );
    await type(tester, 'lending by person');
    expect(find.text('₹4,200 with 2 friends'), findsOneWidget);
    expect(find.text('2 loans still open'), findsOneWidget);
    expect(_inCard(find.text('Arun')), findsOneWidget);
    expect(_inCard(find.text('Divya')), findsOneWidget);
    expect(_inCard(find.text('₹700')), findsOneWidget);
  });

  /// Fakes the text copied in another app; returns what Loopd copies back.
  List<String> clipboard(WidgetTester tester, {String? copied, List<int>? reads}) {
    final copiedBack = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case 'Clipboard.getData':
          reads?.add(1);
          return copied == null ? null : {'text': copied};
        case 'Clipboard.setData':
          copiedBack.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    return copiedBack;
  }

  const copied = 'Tickets  ₹2,400\nsnacks ₹350\n\nhotel ₹4,500\nsnacks ₹350';

  testWidgets('a text tool works on the copied text and copies its result (Phase 10, part 3)', (tester) async {
    await openSheet(tester);
    final reads = <int>[];
    final copiedBack = clipboard(tester, copied: copied, reads: reads);
    await type(tester, 'spent 250 on lunch');
    expect(reads, isEmpty, reason: 'the clipboard is read only for a text tool');
    await type(tester, 'remove repeats');
    expect(reads, hasLength(1));
    expect(_inCard(find.text('Remove repeats')), findsOneWidget);
    expect(_inCard(find.text('Copied · 4 lines')), findsOneWidget);
    expect(_inCard(find.text('Result')), findsOneWidget);
    expect(_inCard(find.text('Tickets ₹2,400')), findsOneWidget);
    expect(_inCard(find.text('snacks ₹350')), findsOneWidget);
    expect(find.text('1 repeated line taken out.'), findsOneWidget);
    await type(tester, 'pull amounts');
    expect(reads, hasLength(1), reason: 'read once while the sheet is open');
    expect(find.text('4 amounts · total ₹7,600'), findsOneWidget);
    await press(tester, 'Copy result');
    expect(copiedBack, ['₹2,400\n₹350\n₹4,500\n₹350']);
    expect(find.text('Result copied'), findsOneWidget);
    expect(find.byType(TextField), findsNothing, reason: 'the sheet closes');
  });

  testWidgets('count words answers in place, with no button', (tester) async {
    await openSheet(tester);
    clipboard(tester, copied: copied);
    await type(tester, 'count words');
    expect(find.text('8 words'), findsOneWidget);
    expect(find.text('4 lines · 53 characters'), findsOneWidget);
    expectNoDraft();
  });

  testWidgets('with nothing copied a text tool says so, and reads again on coming back', (tester) async {
    await openSheet(tester);
    clipboard(tester);
    await type(tester, 'sort lines');
    expect(find.textContaining('Nothing is copied.'), findsOneWidget);
    expect(find.text('Result'), findsNothing);
    expectNoDraft();
    // The owner copies a list in another app and comes back to Loopd.
    clipboard(tester, copied: 'Towel\nTickets');
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing is copied.'), findsNothing);
    expect(_inCard(find.text('Copied · 2 lines')), findsOneWidget);
    expect(find.bySemanticsLabel('Copy result'), findsOneWidget);
  });

  testWidgets('a line it does not understand shows examples to tap (mockup 12b)', (tester) async {
    await openSheet(tester);
    await type(tester, 'blue');
    expect(find.text('Not sure what that is'), findsNothing, reason: 'one word may still be typed');
    expect(find.text('Or type a payment, a loan, a task or a question.'), findsOneWidget);
    await type(tester, 'blue sky');
    expect(find.text('Not sure what that is'), findsOneWidget);
    expect(find.text('Try one of these. Tap one to fill it in.'), findsOneWidget);
    for (final (example, _) in captureExamples) {
      expect(find.bySemanticsLabel(example), findsOneWidget, reason: example);
    }
    await tester.tap(find.bySemanticsLabel('lent 600 to Arun'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'lent 600 to Arun');
    expect(find.text('Not sure what that is'), findsNothing);
    expect(find.bySemanticsLabel('Record loan · ₹600'), findsOneWidget);
  });

  group('Decide for me (Phase 13, part 2)', () {
    Finder deck(String label) => find.descendant(of: find.byType(DecideDeck), matching: find.bySemanticsLabel(label));

    testWidgets('deals the choices, picks only on the tap, and picks again', (tester) async {
      await openSheet(tester, random: _Picks([1, 0, 0]));
      await type(tester, 'dosa, biryani or idli');
      expect(deck('Dosa, Biryani, Idli'), findsOneWidget, reason: 'nothing is picked while typing');
      expect(find.text('Expense'), findsNothing, reason: 'the tiles make room');
      expect(find.text('Pick one'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Pick one'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.bySemanticsLabel('Picking'), findsOneWidget);
      expect(find.text('Biryani'), findsNothing, reason: 'the cards are face down');
      await tester.pumpAndSettle();
      expect(deck('Loopd picked Biryani'), findsOneWidget);
      expect(find.text('Again'), findsOneWidget);

      await press(tester, 'Pick again');
      expect(deck('Loopd picked Dosa'), findsOneWidget);
      await press(tester, 'Pick again');
      expect(deck('Loopd picked Dosa'), findsOneWidget, reason: 'the same answer may come twice');

      await type(tester, '');
      expect(find.byType(DecideDeck), findsNothing);
      expect(find.text('Expense'), findsOneWidget);
      expectNoDraft();
    });

    testWidgets('a changed line forgets the answer, also in the middle of a pick', (tester) async {
      await openSheet(tester, random: _Picks([0, 1, 0]));
      await type(tester, 'tea or coffee');
      await press(tester, 'Pick one');
      expect(deck('Loopd picked Tea'), findsOneWidget);
      await type(tester, 'tea or milk');
      expect(deck('Tea, Milk'), findsOneWidget);
      expect(find.text('Pick one'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Pick one'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      await type(tester, 'tea or juice');
      expect(deck('Tea, Juice'), findsOneWidget);
      expect(find.text('Pick one'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Pick one'));
      await tester.pump(const Duration(milliseconds: 600));
      await type(tester, 'spent 250 on lunch');
      expect(find.byType(DecideDeck), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with animations off the answer shows at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await openSheet(tester, random: _Picks([1]));
      await type(tester, 'tea or coffee');
      await tester.tap(find.bySemanticsLabel('Pick one'));
      await tester.pump();
      await tester.pump();
      expect(deck('Loopd picked Coffee'), findsOneWidget);
    });

    testWidgets('many long choices fit a small phone with large text', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openSheet(tester, random: _Picks([3]));
      await type(
        tester,
        'pick walk home, take the very late night bus, autorickshaw, call Arun for a lift or sleep there',
      );
      expect(tester.takeException(), isNull);
      await press(tester, 'Pick one');
      expect(deck('Loopd picked Call Arun for a lift'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a question it cannot answer shows the examples too', (tester) async {
    await openSheet(tester);
    await type(tester, 'what is the weather');
    expect(find.text('Not sure what that is'), findsOneWidget);
  });
}

/// [finder] in the sheet, not on the screen behind it.
Finder _inCard(Finder finder) => find.descendant(
  of: find.ancestor(of: find.byType(TextField), matching: find.byType(SingleChildScrollView)).first,
  matching: finder,
);

/// A loan from a new bank account, made this month so no year shows.
Future<void> _lend(LedgerEngine ledger, String person, int rupees) async {
  final banks = await ledger.accounts(AccountKind.bank);
  final from = banks.isEmpty
      ? await ledger.addAccount(kind: AccountKind.bank, name: 'Federal Primary', makeDefault: true)
      : banks.first.id;
  final now = DateTime.now();
  await ledger.recordLoan(
    person: person,
    amountPaise: rupees * 100,
    fromAccountId: from,
    occurredAt: DateTime(now.year, now.month, now.day),
  );
}

/// Picks what the test says, in turn.
class _Picks implements Random {
  _Picks(this._next);

  final List<int> _next;

  @override
  int nextInt(int max) => _next.removeAt(0);

  @override
  bool nextBool() => throw UnimplementedError();

  @override
  double nextDouble() => throw UnimplementedError();
}
