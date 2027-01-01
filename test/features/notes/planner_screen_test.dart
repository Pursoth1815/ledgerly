import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/notes/presentation/note_card.dart';
import 'package:loopd/features/notes/presentation/note_colour_picker.dart';

/// The Planner's Notes (mockups 8 and 8b) over an in-memory database.
/// Titles and lines are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 11, 9);

  Future<NotesEngine> pumpPlanner(WidgetTester tester, {Future<void> Function(NotesEngine notes)? seed}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final notes = NotesEngine(database, clock: () => now);
    await seed?.call(notes);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), notesEngineProvider.overrideWithValue(notes)],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: PlannerScreen(clock: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return notes;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openNew(WidgetTester tester) => tap(tester, find.byKey(PlannerScreen.newNoteKey));

  /// Lets the typing pause pass, so the sheet saves.
  Future<void> pause(WidgetTester tester) async {
    await tester.pump(NoteSheet.saveAfter + const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
  }

  Future<void> clearToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  LoopdButton saveButton(WidgetTester tester) =>
      tester.widget<LoopdButton>(find.byWidgetPredicate((w) => w is LoopdButton && w.label == 'Save note'));

  Finder card(String title) => find.bySemanticsLabel(RegExp('^$title, '));

  /// The checklist row still empty.
  final emptyRow = find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == 'List item' && w.controller!.text.isEmpty,
  );

  Future<void> add(WidgetTester tester, String item) async {
    await tester.enterText(find.byKey(NoteSheet.addItemKey), item);
    await tap(tester, find.byKey(NoteSheet.addButtonKey));
  }

  testWidgets('starts empty; + Note opens New note, with Save faded until something is typed', (tester) async {
    await pumpPlanner(tester);
    expect(find.text('No notes yet'), findsOneWidget);
    await openNew(tester);
    expect(find.text('New note'), findsOneWidget);
    expect(find.text('Note · just now'), findsOneWidget);
    expect(saveButton(tester).onTap, isNull);
    await tester.enterText(find.byKey(NoteSheet.titleKey), 'Gate code');
    await tester.pump();
    expect(saveButton(tester).onTap, isNotNull);
  });

  testWidgets('saves as you type, and Save note closes it', (tester) async {
    final notes = await pumpPlanner(tester);
    await openNew(tester);
    await tester.enterText(find.byKey(NoteSheet.titleKey), 'Gate code');
    await tester.enterText(find.byKey(NoteSheet.bodyKey), 'Code is 0000.');
    await pause(tester);
    expect([for (final n in await notes.notes()) n.body], ['Code is 0000.'], reason: 'saved while the sheet is open');

    await tester.enterText(find.byKey(NoteSheet.bodyKey), 'Code is 0000.\nOffice closed on Tuesday.');
    await tap(tester, find.text('Save note'));
    expect(find.text('New note'), findsNothing);
    final saved = await notes.notes();
    expect(saved, hasLength(1), reason: 'one note, not one per save');
    expect(saved.single.body, 'Code is 0000.\nOffice closed on Tuesday.');
    expect(find.text('Gate code'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('closing any other way keeps what was typed; an empty new note is not kept', (tester) async {
    final notes = await pumpPlanner(tester);
    await openNew(tester);
    await tester.enterText(find.byKey(NoteSheet.bodyKey), 'Buy stamps');
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect([for (final n in await notes.notes()) n.body], ['Buy stamps']);

    // With a note there, the shell's round button opens a new one.
    unawaited(showNoteSheet(tester.element(find.byType(PlannerScreen))));
    await tester.pumpAndSettle();
    expect(find.byType(NoteSheet), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Close'));
    expect(await notes.notes(), hasLength(1));
  });

  testWidgets('a checklist: Enter adds each item, ticking, and the status line', (tester) async {
    final notes = await pumpPlanner(tester);
    await openNew(tester);
    await tester.enterText(find.byKey(NoteSheet.titleKey), 'Groceries');
    await tap(tester, find.bySemanticsLabel('Checklist'));
    expect(find.text('Checklist · 0 of 0 left'), findsOneWidget);
    await tester.enterText(find.byKey(NoteSheet.addItemKey), 'Rice');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byKey(NoteSheet.addItemKey));
    expect(field.controller!.text, isEmpty);
    expect(field.focusNode!.hasFocus, isTrue, reason: 'ready for the next one');
    // Typed but not added yet: kept too.
    await tester.enterText(find.byKey(NoteSheet.addItemKey), 'Curd');
    await tester.pump();
    await tap(tester, find.bySemanticsLabel('Tick Rice'));
    expect(find.text('Checklist · 1 of 2 left'), findsOneWidget);
    await tap(tester, find.text('Save note'));

    final note = (await notes.notes()).single;
    expect(note.kind, NoteKind.checklist);
    // Ticked, Rice went to the bottom (owner, 12 Dec 2026).
    expect(note.items, const [NoteItem('Curd'), NoteItem('Rice', done: true)]);
    expect(card('Groceries'), findsOneWidget);
    expect(find.text('Rice'), findsOneWidget);
  });

  testWidgets('the switch turns lines into rows and back', (tester) async {
    await pumpPlanner(tester);
    await openNew(tester);
    await tester.enterText(find.byKey(NoteSheet.bodyKey), 'ID card\n\nCharger');
    await tap(tester, find.bySemanticsLabel('Checklist'));
    expect(find.text('Checklist · 2 of 2 left'), findsOneWidget);
    expect(find.text('ID card'), findsOneWidget);
    expect(find.text('Charger'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Text note'));
    expect(tester.widget<TextField>(find.byKey(NoteSheet.bodyKey)).controller!.text, 'ID card\nCharger');
  });

  testWidgets('Add item adds a row, Enter in a row puts one under it, and a row can be removed', (tester) async {
    await pumpPlanner(tester);
    await openNew(tester);
    await tap(tester, find.bySemanticsLabel('Checklist'));
    await add(tester, 'Umbrella');
    await add(tester, '  ');
    expect(emptyRow, findsNothing, reason: 'nothing typed adds nothing');
    await tester.tap(find.widgetWithText(TextField, 'Umbrella'));
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(emptyRow, findsOneWidget, reason: 'a new empty row');
    await tester.tap(find.widgetWithText(TextField, 'Umbrella'));
    await tester.pumpAndSettle();
    await tap(tester, find.bySemanticsLabel('Remove Umbrella'));
    expect(
      find.byWidgetPredicate((w) => w is TextField && w.controller!.text == 'Umbrella'),
      findsNothing,
      reason: 'the row is gone from the sheet',
    );
  });

  testWidgets('the pin and a colour are saved with the note', (tester) async {
    final notes = await pumpPlanner(tester);
    await openNew(tester);
    await tester.enterText(find.byKey(NoteSheet.titleKey), 'Wi-Fi');
    await tap(tester, find.bySemanticsLabel('Pin note'));
    await tap(tester, find.bySemanticsLabel('Lilac'));
    await tap(tester, find.text('Save note'));
    final note = (await notes.notes()).single;
    expect(note.pinned, isTrue);
    expect(note.colour, NoteColour.lilac);
  });

  testWidgets('the rainbow dot opens a wheel, and any colour on it is saved', (tester) async {
    final notes = await pumpPlanner(tester);
    await openNew(tester);
    await tester.enterText(find.byKey(NoteSheet.titleKey), 'Wi-Fi');
    await tap(tester, find.bySemanticsLabel('Lilac'));
    await tap(tester, find.bySemanticsLabel('Any colour'));
    expect(find.text('Pick a colour'), findsOneWidget);
    // Closing the wheel changes nothing.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('Pick a colour'), findsNothing);
    expect(tester.getSemantics(find.bySemanticsLabel('Lilac')), isSemantics(isSelected: true));
    await tap(tester, find.bySemanticsLabel('Any colour'));
    final wheel = tester.getRect(find.byKey(NoteColourPicker.wheelKey));
    // Down the wheel is a drag on it, not on the sheet. Straight down is 90
    // degrees round: green and yellow half and half.
    await tester.dragFrom(wheel.center, Offset(0, wheel.height));
    await tester.pumpAndSettle();
    expect(find.text('Pick a colour'), findsOneWidget, reason: 'the sheet stays open');
    await tap(tester, find.text('Use this colour'));
    expect(find.text('Pick a colour'), findsNothing);
    await tap(tester, find.text('Save note'));
    expect((await notes.notes()).single.colour, NoteColour.custom(0x80FF00));
  });

  testWidgets('notes fill two columns in turn, pinned first', (tester) async {
    await pumpPlanner(
      tester,
      seed: (notes) async {
        await notes.add(const NoteInput(title: 'One'));
        await notes.add(const NoteInput(title: 'Two'));
        await notes.add(const NoteInput(title: 'Three', pinned: true));
      },
    );
    final three = tester.getTopLeft(card('Three'));
    final one = tester.getTopLeft(card('One'));
    final two = tester.getTopLeft(card('Two'));
    expect(three.dx, lessThan(one.dx), reason: 'pinned first, in the left column');
    expect(two.dx, three.dx, reason: 'the third note goes under the first');
    expect(two.dy, greaterThan(three.dy));
  });

  testWidgets('Pin is on the card; tapping it shows Share and Delete, and tapping again hides them', (tester) async {
    final notes = await pumpPlanner(tester, seed: (notes) => notes.add(const NoteInput(title: 'Bike service')));
    await tap(tester, find.bySemanticsLabel('Pin note'));
    expect((await notes.notes()).single.pinned, isTrue);
    expect(find.bySemanticsLabel('Unpin note'), findsOneWidget);
    expect(find.bySemanticsLabel('Delete note'), findsNothing, reason: 'the note is not picked');

    await tap(tester, card('Bike service'));
    expect(find.bySemanticsLabel('Delete note'), findsOneWidget);
    await tap(tester, card('Bike service'));
    expect(find.bySemanticsLabel('Delete note').hitTestable(), findsNothing);
  });

  testWidgets('Delete has Undo', (tester) async {
    final notes = await pumpPlanner(tester, seed: (notes) => notes.add(const NoteInput(title: 'Gift ideas')));
    await tap(tester, card('Gift ideas'));
    await tap(tester, find.bySemanticsLabel('Delete note'));
    expect(find.text('Note deleted'), findsOneWidget);
    expect(await notes.notes(), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(card('Gift ideas'), findsOneWidget);
    await clearToast(tester);
  });

  testWidgets('a tap outside a picked note lets it go', (tester) async {
    await pumpPlanner(tester, seed: (notes) => notes.add(const NoteInput(title: 'Bike service')));
    await tap(tester, card('Bike service'));
    expect(find.bySemanticsLabel('Delete note').hitTestable(), findsOneWidget);
    await tester.tapAt(const Offset(200, 700));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Delete note').hitTestable(), findsNothing);
  });

  testWidgets('Copy takes what is in the note, not its title', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpPlanner(
      tester,
      seed: (notes) async {
        await notes.add(const NoteInput(title: 'Gate code', body: 'Code is 0000.'));
        await notes.add(const NoteInput(title: 'Only a title'));
        await notes.add(
          const NoteInput(
            title: 'Packing',
            kind: NoteKind.checklist,
            items: [NoteItem('Towel'), NoteItem('Charger', done: true)],
          ),
        );
      },
    );
    // On the card, for words and lists; a title alone has nothing to copy.
    expect(find.bySemanticsLabel('Copy note'), findsNWidgets(2));
    Finder copy(String title) => find.descendant(
      of: find.ancestor(of: find.text(title), matching: find.byType(NoteCard)),
      matching: find.bySemanticsLabel('Copy note'),
    );
    await tap(tester, copy('Gate code'));
    expect(find.text('Note copied'), findsOneWidget);
    expect(find.bySemanticsLabel('Delete note').hitTestable(), findsNothing, reason: 'the note is not picked');
    await clearToast(tester);
    await tap(tester, copy('Packing'));
    await clearToast(tester);
    expect(copied, ['Code is 0000.', '☐ Towel\n☑ Charger']);
  });

  // Owner, 31 Dec 2026: a long press opens the whole note, to read and to
  // edit right there, with Share and Delete at the bottom (1 Jan 2027).
  group('a long press', () {
    Future<NotesEngine> pumpList(WidgetTester tester) => pumpPlanner(
      tester,
      seed: (notes) => notes.add(
        const NoteInput(
          title: 'Packing',
          kind: NoteKind.checklist,
          items: [NoteItem('Charger'), NoteItem('Towel'), NoteItem('Umbrella')],
        ),
      ),
    );

    Future<void> longPress(WidgetTester tester) async {
      await tester.longPress(card('Packing'));
      await tester.pumpAndSettle();
      expect(find.byKey(NoteSheet.windowKey), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse, reason: 'it opens to read: no keyboard until a tap');
    }

    Future<void> tapOutside(WidgetTester tester) async {
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byKey(NoteSheet.windowKey), findsNothing);
    }

    testWidgets('opens after 300 ms, with Share and Delete only', (tester) async {
      await pumpList(tester);
      final press = await tester.startGesture(tester.getCenter(card('Packing')));
      await tester.pump(const Duration(milliseconds: 290));
      expect(find.byKey(NoteSheet.windowKey), findsNothing);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      Finder inside(String label) =>
          find.descendant(of: find.byKey(NoteSheet.windowKey), matching: find.bySemanticsLabel(label));
      expect(inside('Share'), findsOneWidget);
      expect(inside('Delete'), findsOneWidget);
      expect(inside('Pin'), findsNothing);
      expect(inside('Copy'), findsNothing);
      await press.up();
      await tester.pumpAndSettle();
      expect(find.byKey(NoteSheet.windowKey), findsOneWidget, reason: 'letting go does not close it');
    });

    testWidgets('ticks a row there, and the ticked row goes last', (tester) async {
      final notes = await pumpList(tester);
      await longPress(tester);
      await tap(tester, find.bySemanticsLabel('Tick Charger'));
      expect(find.bySemanticsLabel('Untick Charger'), findsOneWidget, reason: 'it stays open');
      await tapOutside(tester);
      expect((await notes.notes()).single.items, const [
        NoteItem('Towel'),
        NoteItem('Umbrella'),
        NoteItem('Charger', done: true),
      ]);
    });

    testWidgets('the line goes through a ticked row first, then the row slides down', (tester) async {
      await pumpList(tester);
      await longPress(tester);
      final charger = find.byWidgetPredicate((w) => w is TextField && w.controller!.text == 'Charger');
      double top() => tester.getTopLeft(charger).dy;

      /// How many of its letters have the line through them.
      int struck() {
        var letters = 0;
        tester
            .state<EditableTextState>(find.descendant(of: charger, matching: find.byType(EditableText)))
            .renderEditable
            .text!
            .visitChildren((span) {
              if (span is TextSpan && span.style?.decoration == TextDecoration.lineThrough) {
                letters += span.text?.length ?? 0;
              }
              return true;
            });
        return letters;
      }

      final start = top();
      await tester.tap(find.bySemanticsLabel('Tick Charger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));
      expect(struck(), inExclusiveRange(0, 'Charger'.length));
      expect(top(), start, reason: 'still in its place');
      await tester.pump(const Duration(milliseconds: 220));
      expect(struck(), 'Charger'.length);
      await tester.pump(const Duration(milliseconds: 60));
      expect(top(), moreOrLessEquals(start, epsilon: 1), reason: 'no jump as it sets off');
      await tester.pump(const Duration(milliseconds: 230));
      final middle = top();
      await tester.pumpAndSettle();
      expect(middle, inExclusiveRange(start, top()));
    });

    testWidgets('edits the title, adds a row, changes the colour, and a tap outside keeps it all', (tester) async {
      final notes = await pumpList(tester);
      await longPress(tester);
      await tester.enterText(find.byKey(NoteSheet.titleKey), 'Packing list');
      await add(tester, 'Torch');
      await tap(tester, find.bySemanticsLabel('Lemon'));
      await tapOutside(tester);
      final note = (await notes.notes()).single;
      expect(note.title, 'Packing list');
      expect([for (final item in note.items) item.text], ['Charger', 'Towel', 'Umbrella', 'Torch']);
      expect(note.colour, NoteColour.lemon);
    });

    testWidgets('Add item stays in view under a long list, above the keyboard', (tester) async {
      await pumpPlanner(
        tester,
        seed: (notes) => notes.add(
          NoteInput(
            title: 'Packing',
            kind: NoteKind.checklist,
            items: [for (var i = 1; i <= 40; i++) NoteItem('Thing $i'), const NoteItem('Packed', done: true)],
          ),
        ),
      );
      await longPress(tester);
      expect(find.byKey(NoteSheet.addItemKey).hitTestable(), findsOneWidget);
      expect(find.text('Share').hitTestable(), findsOneWidget);
      await tap(tester, find.byKey(NoteSheet.addItemKey));
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await tester.pumpAndSettle();
      expect(find.text('Share'), findsNothing, reason: 'the room is the list’s');
      for (final item in ['Torch', 'Rope']) {
        await add(tester, item);
        final field = tester.getRect(find.byKey(NoteSheet.addItemKey));
        expect(field.bottom, lessThan((2340 - 900) / 2.75));
        expect(tester.getRect(find.text(item)).bottom, lessThan(field.top), reason: '$item is shown above it');
        expect(tester.getRect(find.text(item)).top, greaterThan(tester.getRect(find.byKey(NoteSheet.titleKey)).bottom));
      }
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.text('Share').hitTestable(), findsOneWidget);
    });

    testWidgets('a long list fits a small phone with large text, and its keyboard', (tester) async {
      await pumpList(tester);
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await longPress(tester);
      await tap(tester, find.byKey(NoteSheet.addItemKey));
      tester.view.viewInsets = const FakeViewPadding(bottom: 560);
      await tester.pumpAndSettle();
      await add(tester, 'Torch');
      expect(tester.takeException(), isNull);
      expect(find.text('Torch').hitTestable(), findsOneWidget);
    });

    testWidgets('sits above the keyboard', (tester) async {
      await pumpList(tester);
      await longPress(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await tester.pumpAndSettle();
      final bottom = tester.getBottomLeft(find.byKey(NoteSheet.windowKey)).dy;
      expect(bottom, lessThan((2340 - 900) / 2.75));
    });

    testWidgets('Delete keeps what was just typed for Undo', (tester) async {
      final notes = await pumpList(tester);
      await longPress(tester);
      await tester.enterText(find.byKey(NoteSheet.titleKey), 'Packing list');
      await tap(tester, find.byKey(NoteSheet.deleteKey));
      expect(await notes.notes(), isEmpty);
      await tap(tester, find.text('Undo'));
      expect((await notes.notes()).single.title, 'Packing list');
      await clearToast(tester);
    });

    testWidgets('emptied and closed, it is deleted, with Undo', (tester) async {
      final notes = await pumpPlanner(
        tester,
        seed: (notes) => notes.add(const NoteInput(title: 'Packing', body: 'Some words')),
      );
      await longPress(tester);
      await tester.enterText(find.byKey(NoteSheet.titleKey), '');
      await tester.enterText(find.byKey(NoteSheet.bodyKey), '');
      await tapOutside(tester);
      expect(find.text('Note deleted'), findsOneWidget);
      expect(await notes.notes(), isEmpty);
      await tap(tester, find.text('Undo'));
      expect((await notes.notes()).single.title, 'Packing');
      await clearToast(tester);
    });
  });
}
