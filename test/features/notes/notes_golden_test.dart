@Tags(['golden'])
library;

import 'dart:async';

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
import 'package:loopd/features/notes/presentation/note_colour_picker.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for the Planner's Notes (mockups 8 and 8b), in both themes
/// (Mac only). The notes are the mockup's own made-up ones.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  var now = DateTime(2026, 11, 15, 9);

  Future<void> seed(NotesEngine notes) async {
    Future<void> at(DateTime day, NoteInput input) async {
      now = day;
      await notes.add(input);
    }

    await at(
      DateTime(2026, 10, 20, 9),
      const NoteInput(
        title: 'Wi-Fi at home',
        body: 'Restarting the router fixes most issues.\nPlan renews on the 5th.',
        colour: NoteColour.lemon,
      ),
    );
    await at(
      DateTime(2026, 10, 28, 9),
      const NoteInput(
        title: 'Gift ideas',
        body: 'A book on design for a friend.\nAsk about sizes first.',
        colour: NoteColour.rose,
      ),
    );
    await at(
      DateTime(2026, 11, 13, 9),
      const NoteInput(
        title: 'Trichy trip',
        kind: NoteKind.checklist,
        items: [NoteItem('ID card', done: true), NoteItem('Charger'), NoteItem('Umbrella')],
        colour: NoteColour.lilac,
      ),
    );
    await at(
      DateTime(2026, 11, 2, 9),
      const NoteInput(
        title: 'Bike service',
        body: 'Chain cleaned on 2 Nov.\nNext service at 12,000 km.',
        colour: NoteColour.sky,
      ),
    );
    await at(
      DateTime(2026, 11, 14, 9),
      const NoteInput(
        title: 'Groceries for Sunday',
        kind: NoteKind.checklist,
        items: [NoteItem('Rice 5 kg', done: true), NoteItem('Curd'), NoteItem('Tomatoes'), NoteItem('Onions')],
        colour: NoteColour.mint,
      ),
    );
    await at(
      DateTime(2026, 11, 15, 8),
      const NoteInput(
        title: 'Gate code and office hours',
        body: 'Gate code is 0000.\nSociety office: 9 am to 6 pm, closed Tuesday.',
        pinned: true,
      ),
    );
    now = DateTime(2026, 11, 15, 9);
  }

  Future<void> pump(WidgetTester tester, Brightness brightness, {bool withNotes = true}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final notes = NotesEngine(database, clock: () => now);
    if (withNotes) await seed(notes);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), notesEngineProvider.overrideWithValue(notes)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: PlannerScreen(clock: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (name, brightness) in [('dark', Brightness.dark), ('light', Brightness.light)]) {
    testWidgets('Notes, $name', (tester) async {
      await pump(tester, brightness);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/notes_$name.png'));
    });

    testWidgets('Notes, one tapped, $name', (tester) async {
      await pump(tester, brightness);
      await tester.tap(find.bySemanticsLabel(RegExp('^Groceries for Sunday, ')));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/notes_tapped_$name.png'));
    });

    testWidgets('Notes, empty, $name', (tester) async {
      await pump(tester, brightness, withNotes: false);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/notes_empty_$name.png'));
    });

    testWidgets('a saved note window, a checklist, $name', (tester) async {
      await pump(tester, brightness);
      await tester.longPress(find.bySemanticsLabel(RegExp('^Trichy trip, ')));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/note_checklist_$name.png'));
    });

    testWidgets('a long checklist, with Add item in view, $name', (tester) async {
      await pump(tester, brightness);
      await tester.longPress(find.bySemanticsLabel(RegExp('^Trichy trip, ')));
      await tester.pumpAndSettle();
      for (final item in ['Power bank', 'Sunscreen', 'Two towels', 'Medicines', 'Snacks', 'Earphones', 'Cash', 'Hat']) {
        await tester.enterText(find.byKey(NoteSheet.addItemKey), item);
        await tester.tap(find.byKey(NoteSheet.addButtonKey));
        await tester.pumpAndSettle();
      }
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/note_long_list_$name.png'));
    });

    testWidgets('New note, text, $name', (tester) async {
      await pump(tester, brightness);
      // The shell's round button opens it on Notes (owner, 12 Dec 2026).
      unawaited(showNoteSheet(tester.element(find.byType(PlannerScreen))));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(NoteSheet.titleKey), 'Trichy trip');
      await tester.enterText(find.byKey(NoteSheet.bodyKey), 'Leave by 9 pm. Charge the power bank tonight.');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/note_text_$name.png'));
    });

    testWidgets('any colour, from the wheel, $name', (tester) async {
      await pump(tester, brightness);
      await tester.longPress(find.bySemanticsLabel(RegExp('^Trichy trip, ')));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Any colour'));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byKey(NoteColourPicker.wheelKey)) + const Offset(-90, 20));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/note_wheel_$name.png'));
      await tester.tap(find.text('Use this colour'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/note_any_colour_$name.png'));
    });
  }
}
