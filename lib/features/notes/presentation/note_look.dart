import 'package:flutter/widgets.dart';

import '../../../core/planner/planner_types.dart';
import '../../../design_system/loopd_colors.dart';

/// The design system's colours for [colour]: its card tint and its accent.
LoopdNoteColour noteLook(BuildContext context, NoteColour colour) => context.colors.noteColours[colour.index];

/// What a screen reader calls each colour dot.
String noteColourName(NoteColour colour) => switch (colour) {
  NoteColour.sand => 'Sand',
  NoteColour.mint => 'Mint',
  NoteColour.sky => 'Sky',
  NoteColour.rose => 'Rose',
  NoteColour.lilac => 'Lilac',
  NoteColour.lemon => 'Lemon',
};

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// When a note was last edited, as its card says it: "Today", "Yesterday",
/// "2 Nov", or "2 Nov 2025" in another year (mockup 8).
String noteDay(DateTime edited, DateTime now) {
  final day = DateTime(edited.year, edited.month, edited.day);
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) return 'Today';
  if (day == DateTime(today.year, today.month, today.day - 1)) return 'Yesterday';
  final short = '${day.day} ${_months[day.month - 1]}';
  return day.year == today.year ? short : '$short ${day.year}';
}

/// The line under a note's title in the sheet (mockup 8b): "Checklist · 3
/// of 4 left", or "Note · just now".
String noteStatus(NoteKind kind, List<NoteItem> items, {required String when}) {
  if (kind == NoteKind.text) return 'Note · $when';
  final rows = items.where((item) => item.text.trim().isNotEmpty).toList();
  final left = rows.where((item) => !item.done).length;
  return 'Checklist · $left of ${rows.length} left';
}

/// A checklist's rows with the ticked ones last, each part in its own order
/// (owner, 12 Dec 2026): a row ticked goes to the bottom.
List<NoteItem> tickedLast(Iterable<NoteItem> items) => [
  for (final item in items)
    if (!item.done) item,
  for (final item in items)
    if (item.done) item,
];
