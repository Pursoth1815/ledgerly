import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/notes/presentation/note_sheet.dart' show noteLineAt;

/// A note's line to a task (mockup 8d): the text menu's Make a task passes
/// the whole line on, and the line stays in the note. Made-up lines.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 11, 9);

  group('noteLineAt', () {
    const text = 'Buy 2 bulbs, wire and tape\n  Ask the shop about a 6 A switch  \nElectrician comes Saturday';

    test('takes the whole line the offset is in, trimmed', () {
      expect(noteLineAt(text, 0), 'Buy 2 bulbs, wire and tape');
      expect(noteLineAt(text, 8), 'Buy 2 bulbs, wire and tape');
      expect(noteLineAt(text, 30), 'Ask the shop about a 6 A switch');
      expect(noteLineAt(text, text.length), 'Electrician comes Saturday');
    });

    test('an empty line gives nothing, and an offset out of range is held in', () {
      expect(noteLineAt('One\n\nTwo', 4), '');
      expect(noteLineAt('One', -1), 'One');
      expect(noteLineAt('One', 99), 'One');
    });
  });

  Future<List<String>> pump(WidgetTester tester, NoteInput input) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final notes = NotesEngine(database, clock: () => now);
    await notes.add(input);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final made = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), notesEngineProvider.overrideWithValue(notes)],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: PlannerScreen(onMakeTask: (_, line) => made.add(line), clock: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(input.title));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Edit note'));
    await tester.pumpAndSettle();
    return made;
  }

  testWidgets('a checklist item: long-press, Make a task, and the item stays', (tester) async {
    final made = await pump(
      tester,
      const NoteInput(
        title: 'Hall light fix',
        kind: NoteKind.checklist,
        items: [NoteItem('Ask the shop about a 6 A switch'), NoteItem('Buy 2 bulbs, wire and tape')],
      ),
    );
    final item = find.descendant(of: find.byType(NoteSheet), matching: find.text('Buy 2 bulbs, wire and tape'));
    await tester.longPress(item);
    await tester.pumpAndSettle();
    expect(find.text('Save to Loopd'), findsNothing);
    await tester.tap(find.byKey(NoteSheet.makeTaskKey));
    await tester.pumpAndSettle();
    expect(made, ['Buy 2 bulbs, wire and tape']);
    expect(item, findsOneWidget);
  });

  testWidgets('a text note: the line long-pressed, however much is selected', (tester) async {
    final made = await pump(
      tester,
      const NoteInput(title: 'Hall light fix', body: 'Buy 2 bulbs, wire and tape\nAsk the shop about a 6 A switch'),
    );
    final body = find.byKey(NoteSheet.bodyKey);
    await tester.longPressAt(tester.getTopLeft(body) + const Offset(20, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(NoteSheet.makeTaskKey));
    await tester.pumpAndSettle();
    expect(made, ['Buy 2 bulbs, wire and tape']);
  });

  testWidgets('no Make a task without a way to make one', (tester) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final notes = NotesEngine(database, clock: () => now);
    await notes.add(const NoteInput(title: 'Hall light fix', body: 'Buy 2 bulbs'));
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
    await tester.tap(find.text('Hall light fix'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Edit note'));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(NoteSheet.bodyKey));
    await tester.pumpAndSettle();
    expect(find.byKey(NoteSheet.makeTaskKey), findsNothing);
  });
}
