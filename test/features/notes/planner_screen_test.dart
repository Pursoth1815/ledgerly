import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/notes/presentation/note_preview.dart';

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

  testWidgets('a checklist: rows, Enter for the next one, ticking, and the status line', (tester) async {
    final notes = await pumpPlanner(tester);
    await openNew(tester);
    await tester.enterText(find.byKey(NoteSheet.titleKey), 'Groceries');
    await tap(tester, find.bySemanticsLabel('Checklist'));
    expect(find.text('Checklist · 0 of 0 left'), findsOneWidget);
    await tester.enterText(emptyRow, 'Rice');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    await tester.enterText(emptyRow, 'Curd');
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

  testWidgets('Add item adds a row; a row can be removed', (tester) async {
    await pumpPlanner(tester);
    await openNew(tester);
    await tap(tester, find.bySemanticsLabel('Checklist'));
    await tester.enterText(emptyRow, 'Umbrella');
    await tap(tester, find.byKey(NoteSheet.addItemKey));
    expect(emptyRow, findsOneWidget, reason: 'a new empty row');
    await tester.tap(find.text('Umbrella'));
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

  testWidgets('tapping a card shows Pin, Edit and Delete; tapping again hides them', (tester) async {
    final notes = await pumpPlanner(tester, seed: (notes) => notes.add(const NoteInput(title: 'Bike service')));
    expect(find.bySemanticsLabel('Delete note'), findsNothing);
    await tap(tester, card('Bike service'));
    expect(find.bySemanticsLabel('Pin note'), findsOneWidget);
    expect(find.bySemanticsLabel('Edit note'), findsOneWidget);
    expect(find.bySemanticsLabel('Delete note'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Pin note'));
    expect((await notes.notes()).single.pinned, isTrue);
    expect(find.bySemanticsLabel('Unpin note'), findsOneWidget);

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

  testWidgets('Edit opens the note; emptying it and closing deletes it, with Undo', (tester) async {
    final notes = await pumpPlanner(
      tester,
      seed: (notes) => notes.add(const NoteInput(title: 'Old', body: 'Some words')),
    );
    await tap(tester, card('Old'));
    await tap(tester, find.bySemanticsLabel('Edit note'));
    expect(find.text('Edit note'), findsOneWidget);
    expect(find.text('Note · today'), findsOneWidget);
    await tester.enterText(find.byKey(NoteSheet.titleKey), '');
    await tester.enterText(find.byKey(NoteSheet.bodyKey), '');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(find.text('Note deleted'), findsOneWidget);
    expect(await notes.notes(), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await notes.notes()).single.title, 'Old');
    await clearToast(tester);
  });

  // Owner, 12 Dec 2026: a long press shows the whole note, where rows can be
  // ticked, with Pin, Share, Edit and Delete at the bottom.
  group('a long press', () {
    Future<NotesEngine> pumpList(WidgetTester tester) => pumpPlanner(
      tester,
      seed: (notes) async {
        await notes.add(
          const NoteInput(
            title: 'Packing',
            kind: NoteKind.checklist,
            items: [NoteItem('Charger'), NoteItem('Towel'), NoteItem('Umbrella')],
          ),
        );
      },
    );

    Future<void> longPress(WidgetTester tester) async {
      await tester.longPress(card('Packing'));
      await tester.pumpAndSettle();
      expect(find.byKey(NotePreview.previewKey), findsOneWidget);
      expect(find.byType(NoteSheet), findsNothing, reason: 'never opens it to edit');
    }

    testWidgets('ticks a row there, and the ticked row goes last', (tester) async {
      final notes = await pumpList(tester);
      await longPress(tester);
      await tap(tester, find.bySemanticsLabel('Tick Charger'));
      final note = (await notes.notes()).single;
      expect(note.items, const [NoteItem('Towel'), NoteItem('Umbrella'), NoteItem('Charger', done: true)]);
      expect(find.bySemanticsLabel('Untick Charger'), findsOneWidget, reason: 'it stays open, up to date');
      await tap(tester, find.bySemanticsLabel('Untick Charger'));
      expect((await notes.notes()).single.items.where((item) => item.done), isEmpty);
    });

    testWidgets('pins it, opens it to edit, and deletes it with Undo', (tester) async {
      final notes = await pumpList(tester);
      await longPress(tester);
      await tap(tester, find.byKey(NotePreview.pinKey));
      expect((await notes.notes()).single.pinned, isTrue);
      await tap(tester, find.byKey(NotePreview.editKey));
      expect(find.byKey(NotePreview.previewKey), findsNothing);
      expect(find.byType(NoteSheet), findsOneWidget);
      await tap(tester, find.bySemanticsLabel('Close'));

      await longPress(tester);
      await tap(tester, find.byKey(NotePreview.deleteKey));
      expect(await notes.notes(), isEmpty);
      expect(find.text('Undo'), findsOneWidget);
    });

    testWidgets('a tap outside closes it', (tester) async {
      await pumpList(tester);
      await longPress(tester);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byKey(NotePreview.previewKey), findsNothing);
    });
  });
}
