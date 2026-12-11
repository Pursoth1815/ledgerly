/// Notes (proposal section 8, mockups 8 and 8b). Public file of the
/// feature.
///
/// `app/` puts the Planner screen in its tab and passes in the Tasks view
/// and + Task (Phase 7, part 2), and turns Tasks on from Today's card. The
/// capture sheet and Save to Loopd open the note sheet, and `app/` passes in
/// Make a task for a note's line (part 4).
library;

export 'presentation/note_sheet.dart' show MakeTask, NoteSheet, showNoteSheet;
export 'presentation/planner_screen.dart' show PlannerScreen;
export 'presentation/providers/notes_providers.dart' show plannerShowsTasksProvider;
