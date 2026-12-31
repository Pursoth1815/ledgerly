import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/planner/planner_types.dart';
import '../../../core/platform/shared_text.dart';
import '../../../design_system/components/loopd_toast.dart';

final _log = Logger('features.notes');

/// What is in a note without its title: the words, or one line a row with ☐
/// or ☑.
String noteBodyText(NoteInput note) => switch (note.kind) {
  NoteKind.text => note.body.trim(),
  NoteKind.checklist => [
    for (final item in note.items)
      if (item.text.trim().isNotEmpty) '${item.done ? '☑' : '☐'} ${item.text.trim()}',
  ].join('\n'),
};

/// Copies what is in [note], never its title (owner, 31 Dec 2026).
Future<void> copyNote(BuildContext context, NoteInput note) async {
  final text = noteBodyText(note);
  if (text.isEmpty) {
    showLoopdToast(context, 'Nothing under the title to copy', kind: LoopdToastKind.problem);
    return;
  }
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showLoopdToast(context, 'Note copied');
}

/// A note as plain text, to share (owner, 12 Dec 2026): the title, then
/// [noteBodyText].
String noteShareText(NoteInput note) {
  final title = note.title.trim();
  final body = noteBodyText(note);
  return [if (title.isNotEmpty) title, if (body.isNotEmpty) body].join('\n\n');
}

/// Shares [note] as text, or says why it can't.
Future<void> shareNote(BuildContext context, WidgetRef ref, NoteInput note) async {
  final text = noteShareText(note);
  if (text.isEmpty) {
    showLoopdToast(context, 'Write something first, then share it', kind: LoopdToastKind.problem);
    return;
  }
  try {
    await ref.read(shareApiProvider).shareText(text);
  } on PlatformException catch (error, stack) {
    _log.warning('share_failed', error, stack);
    if (context.mounted) showLoopdToast(context, 'Could not open the share screen', kind: LoopdToastKind.problem);
  }
}
