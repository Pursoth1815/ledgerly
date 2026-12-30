import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/planner/notes_engine.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/platform/shared_text.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'note_look.dart';
import 'providers/notes_providers.dart';

final _log = Logger('features.notes');

/// A note as plain text, to share (owner, 12 Dec 2026): the title, then the
/// words, or one line a row with ☐ or ☑.
String noteShareText(NoteInput note) {
  final title = note.title.trim();
  final body = switch (note.kind) {
    NoteKind.text => note.body.trim(),
    NoteKind.checklist => [
      for (final item in note.items)
        if (item.text.trim().isNotEmpty) '${item.done ? '☑' : '☐'} ${item.text.trim()}',
    ].join('\n'),
  };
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

/// Long-press on a note shows all of it, the full width of the screen
/// (owner, 12 Dec 2026). A checklist's rows can be ticked there, and Pin,
/// Share, Edit and Delete sit at the bottom. It never opens the note to edit
/// by itself. A tap outside closes it.
Future<void> showNotePreview(
  BuildContext context,
  Note note, {
  required DateTime now,
  required void Function(Note note) onEdit,
  required void Function(Note note) onDelete,
}) => showGeneralDialog<void>(
  context: context,
  useRootNavigator: true,
  barrierDismissible: true,
  barrierLabel: 'Close',
  barrierColor: context.colors.scrim,
  transitionDuration: LoopdMotion.of(context).standard,
  transitionBuilder: (context, animation, _, child) {
    final curved = CurvedAnimation(parent: animation, curve: LoopdMotion.spring, reverseCurve: Curves.easeIn);
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(curved), child: child),
    );
  },
  pageBuilder: (context, _, _) => NotePreview(note: note, now: now, onEdit: onEdit, onDelete: onDelete),
);

class NotePreview extends ConsumerWidget {
  const NotePreview({required this.note, required this.now, required this.onEdit, required this.onDelete, super.key});

  /// The note as it was long-pressed; what shows follows its changes.
  final Note note;
  final DateTime now;
  final void Function(Note note) onEdit;
  final void Function(Note note) onDelete;

  static const previewKey = ValueKey('note-preview');
  static const pinKey = ValueKey('note-preview-pin');
  static const shareKey = ValueKey('note-preview-share');
  static const editKey = ValueKey('note-preview-edit');
  static const deleteKey = ValueKey('note-preview-delete');

  /// Ticks or unticks the row at [index] of [rows]; ticked rows go last.
  Future<void> _toggle(WidgetRef ref, Note note, List<NoteItem> rows, int index) async {
    final items = [for (final (i, item) in rows.indexed) i == index ? NoteItem(item.text, done: !item.done) : item];
    await ref
        .read(notesEngineProvider)
        .edit(
          note.id,
          NoteInput(
            title: note.title,
            kind: note.kind,
            items: tickedLast(items),
            colour: note.colour,
            pinned: note.pinned,
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // The latest copy, so a tick or a pin shows at once.
    final shown = ref.watch(notesProvider).value?.where((n) => n.id == note.id).firstOrNull ?? note;
    final look = noteLook(context, shown.colour);
    final line = LoopdType.body.copyWith(color: c.textPrimary, fontSize: 18, fontWeight: FontWeight.w500, height: 1.6);
    final rows = tickedLast(shown.items);
    void close() => Navigator.of(context).pop();
    Widget action(Key key, IconData icon, String label, VoidCallback onTap, {Color? colour}) => Expanded(
      child: LoopdPressable(
        key: key,
        label: label,
        onTap: onTap,
        child: SizedBox(
          height: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 21, color: colour ?? c.textPrimary),
              const SizedBox(height: 3),
              Text(
                label,
                style: LoopdType.micro.copyWith(color: colour ?? c.textSecondary, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
    return SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: close,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: LoopdSpace.xxl),
            // A tap on the note itself does not close it.
            child: GestureDetector(
              onTap: () {},
              child: Material(
                key: previewKey,
                color: Color.alphaBlend(look.tint, c.surface),
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned(left: 0, top: 0, bottom: 0, width: 5, child: ColoredBox(color: look.accent)),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(26, 26, 24, 18),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (shown.title.isNotEmpty) ...[
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      shown.title,
                                      style: LoopdType.title.copyWith(
                                        color: c.textPrimary,
                                        fontSize: 26,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                Text(
                                  noteStatus(
                                    shown.kind,
                                    shown.items,
                                    when: noteDay(shown.updatedAt, now).toLowerCase(),
                                  ),
                                  style: LoopdType.caption.copyWith(color: look.accent, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: LoopdSpace.lg),
                                if (shown.isChecklist)
                                  for (final (index, item) in rows.indexed)
                                    LoopdPressable(
                                      key: ValueKey('note-preview-row-$index'),
                                      label: item.done ? 'Untick ${item.text}' : 'Tick ${item.text}',
                                      pressedScale: 0.98,
                                      onTap: () => unawaited(_toggle(ref, shown, rows, index)),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 7),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            AnimatedContainer(
                                              duration: LoopdMotion.of(context).quick,
                                              width: 22,
                                              height: 22,
                                              margin: const EdgeInsets.only(top: 4),
                                              decoration: BoxDecoration(
                                                color: item.done ? look.accent : Colors.transparent,
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(color: look.accent, width: 1.8),
                                              ),
                                              child: item.done
                                                  ? Icon(Icons.check_rounded, size: 15, color: c.onAccent)
                                                  : null,
                                            ),
                                            const SizedBox(width: LoopdSpace.md),
                                            Expanded(
                                              child: Text(
                                                item.text,
                                                style: item.done
                                                    ? line.copyWith(
                                                        color: c.textMuted,
                                                        decoration: TextDecoration.lineThrough,
                                                        decorationColor: c.textMuted,
                                                      )
                                                    : line,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                else
                                  Text(shown.body.trim(), style: line.copyWith(color: c.textSecondary)),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(left: 5),
                          decoration: BoxDecoration(
                            border: Border(top: BorderSide(color: look.accent.withValues(alpha: 0.18))),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm, vertical: 4),
                          child: Row(
                            children: [
                              action(
                                NotePreview.pinKey,
                                shown.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                                shown.pinned ? 'Unpin' : 'Pin',
                                () =>
                                    unawaited(ref.read(notesEngineProvider).setPinned(shown.id, pinned: !shown.pinned)),
                                colour: shown.pinned ? look.accent : null,
                              ),
                              action(
                                NotePreview.shareKey,
                                Icons.share_outlined,
                                'Share',
                                () => unawaited(shareNote(context, ref, shown.input)),
                              ),
                              action(NotePreview.editKey, Icons.edit_outlined, 'Edit', () {
                                close();
                                onEdit(shown);
                              }),
                              action(NotePreview.deleteKey, Icons.delete_outline_rounded, 'Delete', () {
                                close();
                                onDelete(shown);
                              }, colour: c.danger),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
