import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/capture_inbox/capture_inbox_engine.dart';
import '../../core/platform/platform_api.g.dart';
import '../../features/capture/capture.dart';
import '../../features/notes/notes.dart';
import '../../features/review/review.dart';
import '../../features/tasks/tasks.dart';
import 'open_review.dart';

/// Make a task from a line of a note (mockup 8d): Add task with the line as
/// its title, over the note. The note sheet belongs to Notes and the task
/// sheet to Tasks, so `app/` joins the two (architecture rule 3).
void makeTaskFromNote(BuildContext context, String line) => unawaited(showTaskSheet(context, title: line));

/// New note, from the + sheet or Save to Loopd, with Make a task.
Future<void> openNewNote(BuildContext context, {String? text}) =>
    showNoteSheet(context, text: text, onMakeTask: makeTaskFromNote);

/// Save to Loopd (mockup 8c) for text shared into Loopd or chosen in another
/// app's text-selection menu, then the sheet for the answer: Add note, Add
/// task, or the paste sheet for a bank message. Nothing is saved until that
/// sheet saves it.
Future<void> openSaveToLoopd(BuildContext context, SharedTextInfo shared) async {
  final engine = ProviderScope.containerOf(context, listen: false).read(captureInboxEngineProvider);
  final found = await foundInText(engine, shared.text);
  if (!context.mounted) return;
  final saveAs = await showSaveToLoopdSheet(context, text: shared.text, selected: shared.selected, found: found);
  if (saveAs == null || !context.mounted) return;
  switch (saveAs) {
    case SaveAs.note:
      await openNewNote(context, text: shared.text.trim());
    case SaveAs.task:
      final task = taskFromText(shared.text);
      await showTaskSheet(context, title: task.title, details: task.details.isEmpty ? null : task.details);
    case SaveAs.bank:
      await openPasteSheet(context, text: shared.text);
    case SaveAs.ticket || SaveAs.document:
      // Only for a shared file (V9).
      return;
  }
}
