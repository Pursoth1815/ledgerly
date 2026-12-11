import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/planner/notes_engine.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'note_card.dart';
import 'note_sheet.dart';
import 'providers/notes_providers.dart';

/// The Planner tab (mockups 8 and 9): the title with + Note or + Task, the
/// Notes and Tasks switch, and the notes in two columns, pinned first.
/// Tasks belong to their own feature, so `app/` passes in their view as
/// [tasks], the task sheet as [onAddTask], and Make a task for a note's line
/// (8d) as [onMakeTask].
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({this.tasks, this.onAddTask, this.onMakeTask, this.clock = DateTime.now, super.key});

  final Widget? tasks;
  final void Function(BuildContext context)? onAddTask;
  final MakeTask? onMakeTask;
  final DateTime Function() clock;

  static const newNoteKey = ValueKey('planner-new-note');
  static const newTaskKey = ValueKey('planner-new-task');

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  /// The note showing Pin, Edit and Delete; one at a time.
  String? _selected;

  NotesEngine get _engine => ref.read(notesEngineProvider);

  void _tap(Note note) => setState(() => _selected = _selected == note.id ? null : note.id);

  Future<void> _edit(Note? note) async {
    setState(() => _selected = null);
    await showNoteSheet(context, note: note, onMakeTask: widget.onMakeTask, clock: widget.clock);
  }

  Future<void> _delete(Note note) async {
    setState(() => _selected = null);
    final engine = _engine;
    final deleted = await engine.delete(note.id);
    if (!mounted) return;
    showLoopdToast(context, 'Note deleted', action: 'Undo', onAction: () => unawaited(engine.restore(deleted)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final notes = !ref.watch(plannerShowsTasksProvider) || widget.tasks == null;
    final onAddTask = widget.onAddTask;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          // Room at the bottom for the capture button.
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, 28, LoopdSpace.gutter, 120),
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    header: true,
                    child: Text('Planner', style: LoopdType.display.copyWith(color: c.textPrimary)),
                  ),
                ),
                if (notes)
                  _AddButton(key: PlannerScreen.newNoteKey, label: 'Note', onTap: () => _edit(null))
                else if (onAddTask != null)
                  _AddButton(key: PlannerScreen.newTaskKey, label: 'Task', onTap: () => onAddTask(context)),
              ],
            ),
            const SizedBox(height: 14),
            LoopdSegmented<bool>(
              segments: [
                LoopdSegment(value: false, label: 'Notes', color: c.notes),
                LoopdSegment(value: true, label: 'Tasks', color: c.notes),
              ],
              selected: !notes,
              onChanged: (tasks) {
                setState(() => _selected = null);
                ref.read(plannerShowsTasksProvider.notifier).set(tasks: tasks);
              },
            ),
            const SizedBox(height: LoopdSpace.lg),
            if (notes) _notes(c) else widget.tasks!,
          ],
        ),
      ),
    );
  }

  Widget _notes(LoopdColors c) {
    final notesAsync = ref.watch(notesProvider);
    if (notesAsync.hasError) return const LoopdErrorNote('Notes could not be loaded. Switch tabs and come back.');
    final notes = notesAsync.value;
    if (notes == null) return const SizedBox.shrink();
    if (notes.isEmpty) return const _Empty();
    final now = widget.clock();
    Widget card(Note note) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NoteCard(
        key: ValueKey('note-${note.id}'),
        note: note,
        now: now,
        selected: _selected == note.id,
        onTap: () => _tap(note),
        onPin: () => unawaited(_engine.setPinned(note.id, pinned: !note.pinned)),
        onEdit: () => _edit(note),
        onDelete: () => _delete(note),
      ),
    );
    // Two columns, filled in turn, as in the mockup.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final column in [0, 1]) ...[
          if (column == 1) const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                for (final (i, note) in notes.indexed)
                  if (i % 2 == column) card(note),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(LoopdSpace.lg),
      decoration: BoxDecoration(
        color: Color.alphaBlend(c.notesTint, c.background),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(Icons.sticky_note_2_outlined, size: 28, color: c.notes),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No notes yet', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  'Tap + Note to keep a thought or a checklist.',
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// + Note or + Task, in the notes colour (mockups 8 and 9).
class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        label: 'New ${label.toLowerCase()}',
        child: Container(
          height: LoopdSize.minTouch,
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.notes, borderRadius: BorderRadius.circular(22)),
          child: Text(
            '+ $label',
            style: LoopdType.label.copyWith(color: c.onAccent, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
