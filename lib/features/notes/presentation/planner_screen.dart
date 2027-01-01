import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/planner/notes_engine.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'note_card.dart';
import 'note_sheet.dart';
import 'note_text.dart';
import 'providers/notes_providers.dart';

/// The Planner tab (mockups 8 and 9): the title, the Notes and Tasks switch,
/// and the notes in two columns, pinned first. The floating button adds a
/// note or a task, as the switch shows, and an empty list can be tapped to
/// add one (owner, 12 Dec 2026: no + Note or + Task in the header). Tasks
/// belong to their own feature, so `app/` passes in their view as [tasks],
/// and Make a task for a note's line (8d) as [onMakeTask].
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({this.tasks, this.onMakeTask, this.clock = DateTime.now, super.key});

  final Widget? tasks;
  final MakeTask? onMakeTask;
  final DateTime Function() clock;

  /// The empty Notes placeholder, which opens a new note.
  static const newNoteKey = ValueKey('planner-new-note');

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  /// The note showing Share and Delete; one at a time.
  String? _selected;

  NotesEngine get _engine => ref.read(notesEngineProvider);

  void _tap(Note note) => setState(() => _selected = _selected == note.id ? null : note.id);

  void _letGo() {
    if (_selected != null) setState(() => _selected = null);
  }

  void _open(Note note) {
    _letGo();
    showNoteWindow(context, note, onMakeTask: widget.onMakeTask, clock: widget.clock).ignore();
  }

  Future<void> _delete(Note note) async {
    setState(() => _selected = null);
    final engine = _engine;
    final deleted = await engine.delete(note.id);
    if (!mounted) return;
    showLoopdToast(
      context,
      'Note deleted',
      action: 'Undo',
      onAction: () => unawaited(engine.restore(deleted)),
      kind: LoopdToastKind.deleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final notes = !ref.watch(plannerShowsTasksProvider) || widget.tasks == null;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        // A tap on nothing in particular lets the picked note go (owner,
        // 31 Dec 2026). Scrolling keeps it.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _letGo,
          child: ListView(
            // Room at the bottom for the capture button.
            padding: EdgeInsets.fromLTRB(
              LoopdSpace.gutter,
              28,
              LoopdSpace.gutter,
              120 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Semantics(
                container: true,
                header: true,
                child: Text('Planner', style: LoopdType.display.copyWith(color: c.textPrimary)),
              ),
              const SizedBox(height: 14),
              LoopdSegmented<bool>(
                segments: [
                  LoopdSegment(value: false, label: 'Notes', color: c.notes),
                  LoopdSegment(value: true, label: 'Agenda', color: c.notes),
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
      ),
    );
  }

  Widget _notes(LoopdColors c) {
    final notesAsync = ref.watch(notesProvider);
    if (notesAsync.hasError) return const LoopdErrorNote('Notes could not be loaded. Switch tabs and come back.');
    final notes = notesAsync.value;
    if (notes == null) return const _Loading();
    if (notes.isEmpty) {
      return _Empty(
        onTap: () => showNoteSheet(context, onMakeTask: widget.onMakeTask, clock: widget.clock).ignore(),
      );
    }
    final now = widget.clock();
    Widget card(Note note) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NoteCard(
        key: ValueKey('note-${note.id}'),
        note: note,
        now: now,
        selected: _selected == note.id,
        onTap: () => _tap(note),
        onLongPress: () => _open(note),
        onShare: () {
          _letGo();
          unawaited(shareNote(context, ref, note.input));
        },
        onPin: () => unawaited(_engine.setPinned(note.id, pinned: !note.pinned)),
        onCopy: () {
          _letGo();
          copyNote(context, note.input).ignore();
        },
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

/// No notes yet: the whole box opens a new note.
class _Empty extends StatelessWidget {
  const _Empty({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      child: LoopdPressable(
        key: PlannerScreen.newNoteKey,
        onTap: onTap,
        label: 'No notes yet. New note',
        pressedScale: 0.98,
        child: Container(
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
                      'Tap here to keep a thought or a checklist.',
                      style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The notes while they load: two columns of note-shaped boxes.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const LoopdShimmer(
    label: 'Loading notes',
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              LoopdSkeleton.card(height: 150, radius: 20),
              SizedBox(height: 10),
              LoopdSkeleton.card(height: 96, radius: 20),
            ],
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            children: [
              LoopdSkeleton.card(height: 110, radius: 20),
              SizedBox(height: 10),
              LoopdSkeleton.card(height: 136, radius: 20),
            ],
          ),
        ),
      ],
    ),
  );
}
