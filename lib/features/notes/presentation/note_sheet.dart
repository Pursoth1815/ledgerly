import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/planner/notes_engine.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'note_look.dart';
import 'note_preview.dart';

final _log = Logger('features.notes');

/// Opens New note, or Edit note for [note] (mockup 8b). The note is saved as
/// you type (proposal section 8); Save note only closes the sheet. A new
/// note left empty is not kept. A saved note emptied and closed is deleted,
/// with Undo.
///
/// A new note can start with [text], saved to Loopd from another app (8c).
/// It is kept only once it is changed or Save note is tapped.
///
/// With [onMakeTask], the text menu of a line has Make a task (8d), which
/// passes it the whole line. The line stays in the note (owner, 11 Dec 2026).
Future<void> showNoteSheet(
  BuildContext context, {
  Note? note,
  String? text,
  MakeTask? onMakeTask,
  DateTime Function() clock = DateTime.now,
}) async {
  final engine = ProviderScope.containerOf(context, listen: false).read(notesEngineProvider);
  final session = NoteSession(note?.id);
  await showLoopdSheet<void>(
    context: context,
    tall: true,
    builder: (_) => NoteSheet(note: note, text: text, onMakeTask: onMakeTask, session: session, clock: clock),
  );
  await session.written;
  final id = session.id;
  if (!session.empty || id == null) return;
  try {
    final deleted = await engine.delete(id);
    if (context.mounted) {
      showLoopdToast(
        context,
        'Note deleted',
        action: 'Undo',
        onAction: () => unawaited(engine.restore(deleted)),
        kind: LoopdToastKind.deleted,
      );
    }
  } on PlannerException catch (error) {
    _log.warning('empty_note_delete_failed code=${error.code}');
  }
}

/// Opens a new task from a note's [line] (8d). The tasks feature has the
/// task sheet, so `app/` passes this in (architecture rule 3).
typedef MakeTask = void Function(BuildContext context, String line);

/// The whole line of [text] that [offset] is in, trimmed: what Make a task
/// takes, however much of it is selected.
String noteLineAt(String text, int offset) {
  final at = offset.clamp(0, text.length);
  final start = at == 0 ? 0 : text.lastIndexOf('\n', at - 1) + 1;
  final end = text.indexOf('\n', at);
  return text.substring(start, end < 0 ? text.length : end).trim();
}

/// The text menu of a note's field, with Make a task (8d) once a line has
/// words. Loopd's own "Save to Loopd" is left out here: Make a task is
/// the way from a note.
EditableTextContextMenuBuilder noteTextMenu(TextEditingController controller, MakeTask? onMakeTask) =>
    (context, state) {
      final items = [
        for (final item in state.contextMenuButtonItems)
          if (item.label != 'Save to Loopd') item,
      ];
      final make = onMakeTask;
      final line = noteLineAt(controller.text, state.textEditingValue.selection.start);
      if (make == null || line.isEmpty) {
        return AdaptiveTextSelectionToolbar.buttonItems(anchors: state.contextMenuAnchors, buttonItems: items);
      }
      final c = context.colors;
      final buttons = AdaptiveTextSelectionToolbar.getAdaptiveButtons(context, items).toList();
      // First, so a full menu never hides it behind its ⋮ button.
      return AdaptiveTextSelectionToolbar(
        anchors: state.contextMenuAnchors,
        children: [
          TextSelectionToolbarTextButton(
            key: NoteSheet.makeTaskKey,
            padding: TextSelectionToolbarTextButton.getPadding(0, buttons.length + 1),
            onPressed: () {
              state.hideToolbar();
              make(context, line);
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline_rounded, size: 16, color: c.task),
                const SizedBox(width: 6),
                Text(
                  'Make a task',
                  style: LoopdType.label.copyWith(color: c.task, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          ...buttons,
        ],
      );
    };

/// What one open note sheet has written, for [showNoteSheet] to finish
/// once it closes.
class NoteSession {
  NoteSession(this.id);

  /// The note's id: the edited note's, or the new note's once it is saved.
  String? id;

  /// Every write so far, in order.
  Future<void> written = Future.value();

  /// The sheet closed with nothing in the note.
  bool empty = false;
}

/// The note sheet (mockup 8b): the note as a card in its colour, with a
/// large title, a status line and either text or checklist rows; below it,
/// the text or checklist switch, pin and the six colours, then Save note.
class NoteSheet extends ConsumerStatefulWidget {
  const NoteSheet({required this.session, this.note, this.text, this.onMakeTask, this.clock = DateTime.now, super.key});

  final Note? note;

  /// What a new note starts with, from Save to Loopd (8c).
  final String? text;
  final MakeTask? onMakeTask;
  final NoteSession session;
  final DateTime Function() clock;

  static const makeTaskKey = ValueKey('note-make-task');
  static const titleKey = ValueKey('note-title');
  static const bodyKey = ValueKey('note-body');
  static const addItemKey = ValueKey('note-add-item');
  static const shareKey = ValueKey('note-share');

  /// How long typing pauses before it is saved.
  static const saveAfter = Duration(milliseconds: 600);

  @override
  ConsumerState<NoteSheet> createState() => _NoteSheetState();
}

/// One checklist row being edited.
class _Row {
  _Row(String text, {this.done = false}) : text = TextEditingController(text: text);

  static var _next = 0;

  /// Keeps each row's field in place when rows come and go.
  final key = ValueKey('note-row-${_next++}');
  final TextEditingController text;
  final focus = FocusNode();
  bool done;

  void dispose() {
    text.dispose();
    focus.dispose();
  }
}

class _NoteSheetState extends ConsumerState<NoteSheet> with WidgetsBindingObserver {
  /// Read when the sheet opens: the last save runs as it closes.
  late final NotesEngine _engine;
  late final _title = TextEditingController(text: widget.note?.title ?? '');
  late final _body = TextEditingController(text: widget.note?.body ?? widget.text ?? '');
  late NoteKind _kind = widget.note?.kind ?? NoteKind.text;
  late NoteColour _colour = widget.note?.colour ?? NoteColour.sand;
  late bool _pinned = widget.note?.pinned ?? false;
  late final List<_Row> _rows = [
    for (final item in tickedLast(widget.note?.items ?? const <NoteItem>[])) _Row(item.text, done: item.done),
  ];

  /// Where the ticked rows start: they stay at the bottom.
  int get _firstTicked {
    final at = _rows.indexWhere((row) => row.done);
    return at < 0 ? _rows.length : at;
  }

  /// Ticks or unticks [row]: ticked, it goes to the bottom; unticked, back to
  /// the end of the rows still to do (owner, 12 Dec 2026).
  void _toggle(_Row row) => _changed(() {
    row.done = !row.done;
    _rows.remove(row);
    if (row.done) {
      _rows.add(row);
    } else {
      _rows.insert(_firstTicked, row);
    }
  });

  /// Changed since the sheet opened: the status line says "just now".
  bool _edited = false;

  /// A new note that is still only the text it was opened with (8c): it is
  /// kept once it is changed or Save note is tapped, and not if it is
  /// closed as it is.
  late bool _onlyGiven = widget.note == null && (widget.text?.trim().isNotEmpty ?? false);

  /// Changed since the last save.
  bool _dirty = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _engine = ref.read(notesEngineProvider);
    WidgetsBinding.instance.addObserver(this);
    if (_kind == NoteKind.checklist && _rows.isEmpty) _rows.add(_Row(''));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // HiOS freezes Loopd soon after it leaves the screen (ADR 0007).
    if (state != AppLifecycleState.resumed) _save();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _finish();
    _title.dispose();
    _body.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  NoteInput get _input => NoteInput(
    title: _title.text,
    kind: _kind,
    body: _kind == NoteKind.text ? _body.text : '',
    items: _kind == NoteKind.checklist ? [for (final row in _rows) NoteItem(row.text.text, done: row.done)] : const [],
    colour: _colour,
    pinned: _pinned,
  );

  /// Something changed: save it once typing pauses.
  void _changed([VoidCallback? change]) {
    setState(() {
      change?.call();
      _onlyGiven = false;
      _edited = true;
      _dirty = true;
    });
    _timer?.cancel();
    _timer = Timer(NoteSheet.saveAfter, _save);
  }

  /// Writes what is in the sheet now, after the writes before it. An empty
  /// note is not written: [showNoteSheet] deletes a saved one when the sheet
  /// closes.
  void _save() {
    _timer?.cancel();
    if (!_dirty) return;
    _dirty = false;
    final input = _input;
    if (input.isEmpty) return;
    final session = widget.session;
    session.written = session.written.then((_) async {
      try {
        final id = session.id;
        if (id == null) {
          session.id = await _engine.add(input);
        } else {
          await _engine.edit(id, input);
        }
      } on PlannerException catch (error) {
        // Deleted while open, or emptied in between: nothing to keep.
        _log.warning('note_save_failed code=${error.code}');
      }
    });
  }

  /// The sheet is closing: save the rest and say whether the note is empty.
  void _finish() {
    _save();
    widget.session.empty = _onlyGiven || _input.isEmpty;
  }

  void _close() {
    _finish();
    Navigator.of(context).pop();
  }

  /// Opens Android's share sheet with the note as text.
  Future<void> _share() => shareNote(context, ref, _input);

  /// Save note keeps the given text too.
  void _keep() {
    if (_onlyGiven) {
      _onlyGiven = false;
      _dirty = true;
    }
    _close();
  }

  void _useKind(NoteKind kind) {
    if (kind == _kind) return;
    _changed(() {
      if (kind == NoteKind.checklist) {
        // Each line becomes a row.
        for (final row in _rows) {
          row.dispose();
        }
        _rows
          ..clear()
          ..addAll([
            for (final line in _body.text.split('\n'))
              if (line.trim().isNotEmpty) _Row(line.trim()),
          ]);
        if (_rows.isEmpty) _rows.add(_Row(''));
      } else {
        _body.text = [
          for (final row in _rows)
            if (row.text.text.trim().isNotEmpty) row.text.text.trim(),
        ].join('\n');
      }
      _kind = kind;
    });
  }

  /// A new row after [after], or after the last one still to do, ready to
  /// type in. It never goes among the ticked rows.
  void _addRow({int? after}) {
    final row = _Row('');
    final at = after == null ? _firstTicked : min(after + 1, _firstTicked);
    _changed(() => _rows.insert(at, row));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) row.focus.requestFocus();
    });
  }

  void _removeRow(_Row row) {
    final index = _rows.indexOf(row);
    _changed(() => _rows.remove(row));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      row.dispose();
      if (mounted && _rows.isNotEmpty) _rows[(index - 1).clamp(0, _rows.length - 1)].focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final look = noteLook(context, _colour);
    final isNew = widget.note == null;
    final empty = _input.isEmpty;
    final when = _edited || isNew ? 'just now' : noteDay(widget.note!.updatedAt, widget.clock()).toLowerCase();
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _finish();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(isNew ? 'New note' : 'Edit note', style: LoopdType.title.copyWith(color: c.textPrimary)),
                ),
              ),
              // Share the note as text (owner, 12 Dec 2026).
              Semantics(
                container: true,
                child: LoopdRoundButton(
                  key: NoteSheet.shareKey,
                  icon: Icons.share_outlined,
                  iconSize: 18,
                  size: 40,
                  label: 'Share note',
                  background: c.surfaceRaised,
                  foreground: c.textPrimary,
                  onTap: _share,
                ),
              ),
              const SizedBox(width: LoopdSpace.sm),
              Semantics(
                container: true,
                child: LoopdRoundButton(
                  icon: Icons.close_rounded,
                  iconSize: 18,
                  size: 40,
                  label: 'Close',
                  background: c.surfaceRaised,
                  foreground: c.textPrimary,
                  onTap: _close,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(child: _card(c, look, when)),
          const SizedBox(height: 14),
          _controls(c, look),
          const SizedBox(height: 14),
          LoopdButton(label: 'Save note', onTap: isNew && empty ? null : _keep),
        ],
      ),
    );
  }

  Widget _card(LoopdColors c, LoopdNoteColour look, String when) {
    final motion = LoopdMotion.of(context);
    return AnimatedContainer(
      duration: motion.standard,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Color.alphaBlend(look.tint, c.surface), borderRadius: BorderRadius.circular(24)),
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, bottom: 0, width: 5, child: ColoredBox(color: look.accent)),
          Padding(
            // Roomier than before, with larger words (owner, 12 Dec 2026).
            padding: const EdgeInsets.fromLTRB(24, 26, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: NoteSheet.titleKey,
                        controller: _title,
                        autofocus: widget.note == null && !_onlyGiven,
                        // A long title wraps instead of scrolling sideways.
                        minLines: 1,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => _changed(),
                        style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 28, letterSpacing: -0.3),
                        cursorColor: look.accent,
                        decoration: InputDecoration.collapsed(
                          hintText: 'Give it a title',
                          hintStyle: LoopdType.title.copyWith(color: c.textMuted, fontSize: 28, letterSpacing: -0.3),
                        ),
                      ),
                    ),
                    if (_pinned) ...[
                      const SizedBox(width: 10),
                      Icon(Icons.push_pin_rounded, size: 18, color: look.accent, semanticLabel: 'Pinned'),
                    ],
                  ],
                ),
                const SizedBox(height: LoopdSpace.sm),
                Text(
                  noteStatus(_kind, _input.items, when: when),
                  style: LoopdType.caption.copyWith(color: look.accent, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: LoopdSpace.xl),
                Expanded(child: _kind == NoteKind.text ? _textBody(c, look) : _checklist(c, look)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _textBody(LoopdColors c, LoopdNoteColour look) => TextField(
    key: NoteSheet.bodyKey,
    controller: _body,
    expands: true,
    maxLines: null,
    keyboardType: TextInputType.multiline,
    textCapitalization: TextCapitalization.sentences,
    textAlignVertical: TextAlignVertical.top,
    contextMenuBuilder: noteTextMenu(_body, widget.onMakeTask),
    onChanged: (_) => _changed(),
    style: LoopdType.body.copyWith(color: c.textSecondary, fontSize: 18, fontWeight: FontWeight.w500, height: 1.65),
    cursorColor: look.accent,
    decoration: InputDecoration.collapsed(
      hintText: 'Start typing…',
      hintStyle: LoopdType.body.copyWith(color: c.textMuted, fontSize: 18, fontWeight: FontWeight.w500, height: 1.65),
    ),
  );

  Widget _checklist(LoopdColors c, LoopdNoteColour look) => ListView(
    padding: EdgeInsets.zero,
    children: [
      for (final (index, row) in _rows.indexed)
        _ChecklistRow(
          key: row.key,
          row: row,
          look: look,
          onToggle: () => _toggle(row),
          onChanged: _changed,
          onNext: () => _addRow(after: index),
          onRemove: _rows.length > 1 || row.text.text.isNotEmpty ? () => _removeRow(row) : null,
          onMakeTask: widget.onMakeTask,
        ),
      Semantics(
        container: true,
        child: LoopdPressable(
          key: NoteSheet.addItemKey,
          onTap: _addRow,
          label: 'Add item',
          pressedScale: 0.98,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
            child: Row(
              children: [
                Icon(Icons.add_rounded, size: 20, color: c.textMuted),
                const SizedBox(width: 10),
                Text(
                  'Add item',
                  style: LoopdType.body.copyWith(color: c.textMuted, fontSize: 18, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  Widget _controls(LoopdColors c, LoopdNoteColour look) {
    Widget kindButton(NoteKind kind, IconData icon, String label) {
      final on = _kind == kind;
      return Semantics(
        container: true,
        child: LoopdPressable(
          onTap: () => _useKind(kind),
          label: label,
          selected: on,
          pressedScale: 0.94,
          child: AnimatedContainer(
            duration: LoopdMotion.of(context).quick,
            width: 44,
            height: 36,
            decoration: BoxDecoration(
              color: on ? look.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 18, color: on ? c.onAccent : c.textSecondary),
          ),
        ),
      );
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              kindButton(NoteKind.text, Icons.notes_rounded, 'Text note'),
              const SizedBox(width: 4),
              kindButton(NoteKind.checklist, Icons.checklist_rounded, 'Checklist'),
            ],
          ),
        ),
        const SizedBox(width: LoopdSpace.sm),
        Semantics(
          container: true,
          child: LoopdPressable(
            onTap: () => _changed(() => _pinned = !_pinned),
            label: 'Pin note',
            selected: _pinned,
            pressedScale: 0.94,
            child: AnimatedContainer(
              duration: LoopdMotion.of(context).quick,
              width: LoopdSize.minTouch,
              height: LoopdSize.minTouch,
              decoration: BoxDecoration(color: _pinned ? look.accent : c.surfaceRaised, shape: BoxShape.circle),
              child: Icon(
                _pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                size: 18,
                color: _pinned ? c.onAccent : c.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: LoopdSpace.xs),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              for (final colour in NoteColour.values)
                Flexible(
                  child: _ColourDot(
                    look: noteLook(context, colour),
                    name: noteColourName(colour),
                    chosen: colour == _colour,
                    ring: c.surface,
                    onTap: () => _changed(() => _colour = colour),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.row,
    required this.look,
    required this.onToggle,
    required this.onChanged,
    required this.onNext,
    required this.onRemove,
    this.onMakeTask,
    super.key,
  });

  final _Row row;
  final MakeTask? onMakeTask;
  final LoopdNoteColour look;
  final VoidCallback onToggle;
  final VoidCallback onChanged;
  final VoidCallback onNext;

  /// Null for the only row while it is empty.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    final name = row.text.text.trim().isEmpty ? 'this row' : row.text.text.trim();
    // A little space between rows (owner, 12 Dec 2026).
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
        child: Row(
          children: [
            Transform.translate(
              offset: const Offset(-10, 0),
              child: Semantics(
                container: true,
                child: LoopdPressable(
                  onTap: onToggle,
                  label: row.done ? 'Untick $name' : 'Tick $name',
                  selected: row.done,
                  pressedScale: 0.9,
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: AnimatedContainer(
                        duration: motion.standard,
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: row.done ? look.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: look.accent, width: 1.8),
                        ),
                        child: AnimatedScale(
                          scale: row.done ? 1 : 0,
                          duration: motion.emphasis,
                          curve: LoopdMotion.spring,
                          child: Icon(Icons.check_rounded, size: 14, color: c.onAccent),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Transform.translate(
                offset: const Offset(-6, 0),
                child: TextField(
                  controller: row.text,
                  focusNode: row.focus,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => onChanged(),
                  onSubmitted: (_) => onNext(),
                  contextMenuBuilder: noteTextMenu(row.text, onMakeTask),
                  style: LoopdType.body.copyWith(
                    color: row.done ? c.textMuted : c.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    decoration: row.done ? TextDecoration.lineThrough : null,
                    decorationColor: c.textMuted,
                  ),
                  cursorColor: look.accent,
                  decoration: InputDecoration.collapsed(
                    hintText: 'List item',
                    hintStyle: LoopdType.body.copyWith(color: c.textMuted, fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ),
            // Remove shows on the row being typed in. It counts as part of
            // the field, so tapping it does not close the keyboard first and
            // take the button away mid-tap.
            ListenableBuilder(
              listenable: row.focus,
              builder: (context, _) => row.focus.hasFocus && onRemove != null
                  ? TextFieldTapRegion(
                      child: LoopdRoundButton(
                        icon: Icons.close_rounded,
                        iconSize: 16,
                        size: 36,
                        label: 'Remove $name',
                        background: Colors.transparent,
                        foreground: c.textMuted,
                        onTap: onRemove,
                      ),
                    )
                  : const SizedBox(width: 36),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColourDot extends StatelessWidget {
  const _ColourDot({
    required this.look,
    required this.name,
    required this.chosen,
    required this.ring,
    required this.onTap,
  });

  final LoopdNoteColour look;
  final String name;
  final bool chosen;

  /// The gap between the dot and its ring: the sheet's own colour.
  final Color ring;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: LoopdPressable(
      onTap: onTap,
      label: name,
      selected: chosen,
      pressedScale: 0.9,
      child: SizedBox(
        width: 32,
        height: LoopdSize.minTouch,
        child: Center(
          child: AnimatedContainer(
            duration: LoopdMotion.of(context).quick,
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: look.accent,
              shape: BoxShape.circle,
              boxShadow: chosen
                  // The accent ring first, then the gap over it.
                  ? [BoxShadow(color: look.accent, spreadRadius: 4), BoxShadow(color: ring, spreadRadius: 2)]
                  : null,
            ),
          ),
        ),
      ),
    ),
  );
}
