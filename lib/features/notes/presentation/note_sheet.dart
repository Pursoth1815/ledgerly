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
import 'note_colour_picker.dart';
import 'note_look.dart';
import 'note_text.dart';

final _log = Logger('features.notes');

/// Opens New note (mockup 8b). The note is saved as you type (proposal
/// section 8); Save note only closes the sheet. A note left empty is not
/// kept.
///
/// A new note can start with [text], saved to Loopd from another app (8c).
/// It is kept only once it is changed or Save note is tapped.
///
/// With [onMakeTask], the text menu of a line has Make a task (8d), which
/// passes it the whole line. The line stays in the note (owner, 11 Dec 2026).
Future<void> showNoteSheet(
  BuildContext context, {
  String? text,
  MakeTask? onMakeTask,
  DateTime Function() clock = DateTime.now,
}) => _finishing(
  context,
  NoteSession(null),
  (session) => showLoopdSheet<bool>(
    context: context,
    tall: true,
    builder: (_) => NoteSheet(text: text, onMakeTask: onMakeTask, session: session, clock: clock),
  ),
);

/// A long press on [note] opens all of it in a window the width of the
/// screen, to read and to edit right there: its title, words, rows and
/// colour, with Share and Delete at the bottom; Pin and Copy are on its card
/// (owner, 1 Jan 2027). It is saved as you type; a tap outside closes it. Emptied, it is deleted, with Undo.
Future<void> showNoteWindow(
  BuildContext context,
  Note note, {
  MakeTask? onMakeTask,
  DateTime Function() clock = DateTime.now,
}) => _finishing(
  context,
  NoteSession(note.id),
  (session) => showGeneralDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: context.colors.scrim,
    transitionDuration: LoopdMotion.of(context).quick,
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: LoopdMotion.spring, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(curved), child: child),
      );
    },
    pageBuilder: (_, _, _) => NoteSheet(note: note, onMakeTask: onMakeTask, session: session, clock: clock),
  ),
);

/// Shows a note with [show], then deletes it, with Undo, when it was closed
/// empty or with Delete (true).
Future<void> _finishing(
  BuildContext context,
  NoteSession session,
  Future<bool?> Function(NoteSession session) show,
) async {
  final engine = ProviderScope.containerOf(context, listen: false).read(notesEngineProvider);
  final deleted = await show(session) ?? false;
  await session.written;
  final id = session.id;
  if (!(session.empty || deleted) || id == null) return;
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

/// A note being written (mockup 8b), as a card in its colour: a large title,
/// a status line and either text or checklist rows. A new note is a sheet,
/// with the text or checklist switch, pin and the colours below it, then
/// Save note. A saved [note] is a window ([showNoteWindow]).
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
  static const anyColourKey = ValueKey('note-any-colour');

  /// The field for the next item, and its +.
  static const addItemKey = ValueKey('note-add-item');
  static const addButtonKey = ValueKey('note-add-button');
  static const shareKey = ValueKey('note-share');
  static const windowKey = ValueKey('note-window');
  static const deleteKey = ValueKey('note-delete');

  /// How long typing pauses before it is saved.
  static const saveAfter = Duration(milliseconds: 600);

  @override
  ConsumerState<NoteSheet> createState() => _NoteSheetState();
}

/// One checklist row being edited.
class _Row {
  _Row(String text, {this.done = false}) : text = _RowText(text);

  /// Keeps each row's field in place when rows come and go, and tells how
  /// tall it is.
  final key = GlobalKey();
  final _RowText text;
  final focus = FocusNode();
  bool done;

  void dispose() {
    text.dispose();
    focus.dispose();
  }
}

/// A row's words with a line through the first [struck] of them, from 0 to
/// 1, so a tick strikes them out gradually, over as many lines as they take.
class _RowText extends TextEditingController {
  _RowText(String text) : super(text: text);

  double struck = 0;
  Color? line;

  @override
  TextSpan buildTextSpan({required BuildContext context, required bool withComposing, TextStyle? style}) {
    final through = style?.copyWith(decoration: TextDecoration.lineThrough, decorationColor: line);
    if (struck == 0) return super.buildTextSpan(context: context, withComposing: withComposing, style: style);
    if (struck == 1) return super.buildTextSpan(context: context, withComposing: withComposing, style: through);
    // Whole letters only: a Tamil letter can be several characters.
    final letters = text.characters;
    final at = (letters.length * struck).round();
    return TextSpan(
      style: style,
      children: [
        TextSpan(text: letters.take(at).string, style: through),
        TextSpan(text: letters.skip(at).string),
      ],
    );
  }
}

class _NoteSheetState extends ConsumerState<NoteSheet> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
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

  /// The next item, typed in the field under the list. It stays in view
  /// however long the list is (40a, owner, 1 Jan 2027).
  final _next = TextEditingController();
  final _nextFocus = FocusNode();

  /// The item just added, tinted while more are typed.
  _Row? _added;

  /// Where the ticked rows start: they stay at the bottom.
  int get _firstTicked {
    final at = _rows.indexWhere((row) => row.done);
    return at < 0 ? _rows.length : at;
  }

  /// How long the line takes to go through a ticked row.
  static const _strike = Duration(milliseconds: 420);

  /// Rows sliding to their new places, and how far from them each started.
  late final _slide = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));
  var _slideFrom = const <_Row, double>{};

  /// Ticked or unticked rows still in their old place.
  final _toMove = <_Row>[];
  Timer? _moveTimer;

  /// Ticks or unticks [row]. The line goes through it first; then the row
  /// slides away (owner, 1 Jan 2027).
  void _toggle(_Row row) {
    _changed(() => row.done = !row.done);
    _toMove
      ..remove(row)
      ..add(row);
    _moveTimer?.cancel();
    if (LoopdMotion.of(context).reduced) {
      _moveToggled();
    } else {
      _moveTimer = Timer(_strike + const Duration(milliseconds: 60), _moveToggled);
    }
  }

  double _slidOff(_Row row) => (_slideFrom[row] ?? 0) * (1 - Curves.easeInOutCubic.transform(_slide.value));

  /// Where each row starts, from their heights. One off screen in a long
  /// list has none, and counts as the shortest.
  Map<_Row, double> _tops() {
    var top = 0.0;
    final tops = <_Row, double>{};
    for (final row in _rows) {
      tops[row] = top;
      top += row.key.currentContext?.size?.height ?? LoopdSize.minTouch;
    }
    return tops;
  }

  /// Ticked rows go to the bottom; unticked ones back to the end of the rows
  /// still to do (owner, 12 Dec 2026).
  void _moveToggled() {
    final before = _tops();
    final wasOff = {for (final row in _rows) row: _slidOff(row)};
    _changed(() {
      for (final row in _toMove) {
        if (!_rows.remove(row)) continue;
        if (row.done) {
          _rows.add(row);
        } else {
          _rows.insert(_firstTicked, row);
        }
      }
      _toMove.clear();
      final after = _tops();
      _slideFrom = {for (final row in _rows) row: before[row]! + wasOff[row]! - after[row]!};
    });
    if (LoopdMotion.of(context).reduced) {
      _slide.value = 1;
    } else {
      _slide.forward(from: 0).ignore();
    }
  }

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
    _nextFocus.addListener(_focusMoved);
  }

  void _focusMoved() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // HiOS freezes Loopd soon after it leaves the screen (ADR 0007).
    if (state != AppLifecycleState.resumed) _save();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _moveTimer?.cancel();
    _slide.dispose();
    _finish();
    _title.dispose();
    _body.dispose();
    _next.dispose();
    _nextFocus.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  NoteInput get _input => NoteInput(
    title: _title.text,
    kind: _kind,
    body: _kind == NoteKind.text ? _body.text : '',
    // A row just ticked may still be on its way down.
    items: _kind == NoteKind.checklist
        ? tickedLast([
            for (final row in _rows) NoteItem(row.text.text, done: row.done),
            // Still in the field: kept if the note closes now.
            NoteItem(_next.text),
          ])
        : const [],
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
      } else {
        _body.text = [
          for (final text in [for (final row in _rows) row.text.text, _next.text])
            if (text.trim().isNotEmpty) text.trim(),
        ].join('\n');
        _next.clear();
      }
      _kind = kind;
    });
  }

  /// A new row after the one at [after], ready to type in. It never goes
  /// among the ticked rows.
  void _addRow({required int after}) {
    final row = _Row('');
    _changed(() => _rows.insert(min(after + 1, _firstTicked), row));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) row.focus.requestFocus();
    });
  }

  /// Puts what is in the field at the end of the rows still to do, in view,
  /// with the field ready for the next one.
  void _addNext() {
    _nextFocus.requestFocus();
    final text = _next.text.trim();
    if (text.isEmpty) return;
    final row = _Row(text);
    _changed(() {
      _rows.insert(_firstTicked, row);
      _next.clear();
      _added = row;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final at = row.key.currentContext;
      if (!mounted || at == null) return;
      Scrollable.ensureVisible(at, alignment: 1, duration: LoopdMotion.of(context).standard).ignore();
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
    final saved = widget.note;
    final when = _edited || saved == null ? 'just now' : noteDay(saved.updatedAt, widget.clock()).toLowerCase();
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _finish();
      },
      child: saved != null
          ? _window(c, look, when)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('New note', style: LoopdType.title.copyWith(color: c.textPrimary)),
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
                LoopdButton(label: 'Save note', onTap: _input.isEmpty ? null : _keep),
              ],
            ),
    );
  }

  /// The window a saved note opens in: as tall as the note needs, above the
  /// keyboard.
  Widget _window(LoopdColors c, LoopdNoteColour look, String when) {
    Widget action(Key key, IconData icon, String label, VoidCallback onTap, {Color? colour}) => Expanded(
      child: Semantics(
        container: true,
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
      ),
    );
    final list = _kind == NoteKind.checklist;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final typing = list && _nextFocus.hasFocus && keyboard > 0;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: typing ? LoopdSpace.md : LoopdSpace.xxl),
            child: Material(
              key: NoteSheet.windowKey,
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
                      // A list's title stays too, above the rows.
                      if (list)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(26, 26, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _heading(c, look, when),
                          ),
                        ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(list ? 16 : 26, list ? 0 : 26, list ? 16 : 24, list ? 0 : 18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: list ? _checklist() : [..._heading(c, look, when), _textBody(c, look)],
                          ),
                        ),
                      ),
                      if (list)
                        Padding(padding: EdgeInsets.fromLTRB(21, 8, 16, typing ? 12 : 10), child: _addField(c, look)),
                      // While items are typed, the room is the list's.
                      if (!typing)
                        Padding(padding: const EdgeInsets.fromLTRB(21, 0, 16, 10), child: _controls(c, look)),
                      if (!typing)
                        Container(
                          margin: const EdgeInsets.only(left: 5),
                          decoration: BoxDecoration(
                            border: Border(top: BorderSide(color: look.accent.withValues(alpha: 0.18))),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm, vertical: 4),
                          child: Row(
                            children: [
                              action(NoteSheet.shareKey, Icons.share_outlined, 'Share', _share),
                              action(
                                NoteSheet.deleteKey,
                                Icons.delete_outline_rounded,
                                'Delete',
                                () => Navigator.of(context).pop(true),
                                colour: c.danger,
                              ),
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
                ..._heading(c, look, when),
                Expanded(
                  child: _kind == NoteKind.text
                      ? _textBody(c, look)
                      : SingleChildScrollView(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _checklist()),
                        ),
                ),
                if (_kind == NoteKind.checklist)
                  Padding(padding: const EdgeInsets.only(top: 8), child: _addField(c, look)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The title and the status line.
  List<Widget> _heading(LoopdColors c, LoopdNoteColour look, String when) => [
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
  ];

  Widget _textBody(LoopdColors c, LoopdNoteColour look) => TextField(
    key: NoteSheet.bodyKey,
    controller: _body,
    // The sheet's fills what is left; the window's grows with the words.
    expands: widget.note == null,
    maxLines: null,
    minLines: widget.note == null ? null : 3,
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

  List<Widget> _checklist() {
    final look = noteLook(context, _colour);
    return [
      for (final (index, row) in _rows.indexed)
        AnimatedBuilder(
          key: row.key,
          animation: _slide,
          builder: (context, child) => Transform.translate(offset: Offset(0, _slidOff(row)), child: child),
          child: AnimatedContainer(
            duration: LoopdMotion.of(context).standard,
            // The tint is a little wider than the row.
            padding: widget.note == null ? null : const EdgeInsets.only(left: 10, right: 8),
            decoration: BoxDecoration(
              color: look.accent.withValues(alpha: row == _added && _nextFocus.hasFocus ? 0.16 : 0),
              borderRadius: BorderRadius.circular(14),
            ),
            child: _ChecklistRow(
              row: row,
              look: look,
              onToggle: () => _toggle(row),
              onChanged: _changed,
              onNext: () => _addRow(after: index),
              onRemove: () => _removeRow(row),
              onMakeTask: widget.onMakeTask,
            ),
          ),
        ),
    ];
  }

  /// Add item: type, then + or Enter, one after another.
  Widget _addField(LoopdColors c, LoopdNoteColour look) => AnimatedContainer(
    duration: LoopdMotion.of(context).quick,
    padding: const EdgeInsetsDirectional.only(start: 20, end: 4),
    decoration: BoxDecoration(
      color: c.textPrimary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: _nextFocus.hasFocus ? look.accent : Colors.transparent, width: 2),
    ),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            key: NoteSheet.addItemKey,
            controller: _next,
            focusNode: _nextFocus,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _changed(),
            // Instead of moving on to another field.
            onEditingComplete: _addNext,
            style: LoopdType.body.copyWith(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
            cursorColor: look.accent,
            decoration: InputDecoration.collapsed(
              hintText: 'Add item',
              hintStyle: LoopdType.body.copyWith(color: c.textSecondary, fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        // Part of the field, so a tap doesn't close the keyboard first.
        TextFieldTapRegion(
          child: Semantics(
            container: true,
            child: LoopdPressable(
              key: NoteSheet.addButtonKey,
              onTap: _addNext,
              label: 'Add item',
              pressedScale: 0.9,
              child: SizedBox.square(
                dimension: LoopdSize.minTouch,
                child: Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: look.accent, shape: BoxShape.circle),
                    child: Icon(Icons.add_rounded, size: 24, color: c.onAccent),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _pickColour() async {
    final picked = await showNoteColourPicker(context, _colour);
    if (picked != null && mounted) _changed(() => _colour = picked);
  }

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
        // The window has Pin at the bottom.
        if (widget.note == null) ...[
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
        ],
        const SizedBox(width: LoopdSpace.xs),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              for (final colour in NoteColour.values)
                Flexible(
                  child: _ColourDot(
                    accent: noteLook(context, colour).accent,
                    name: noteColourName(colour),
                    chosen: colour == _colour,
                    ring: c.surface,
                    onTap: () => _changed(() => _colour = colour),
                  ),
                ),
              // Any other colour, from the wheel (owner, 1 Jan 2027).
              Flexible(
                child: _ColourDot(
                  key: NoteSheet.anyColourKey,
                  accent: _colour.rgb == null ? null : noteDot(context, _colour),
                  rainbow: true,
                  name: 'Any colour',
                  chosen: _colour.rgb != null,
                  ring: c.surface,
                  onTap: _pickColour,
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
  });

  final _Row row;
  final MakeTask? onMakeTask;
  final LoopdNoteColour look;
  final VoidCallback onToggle;
  final VoidCallback onChanged;
  final VoidCallback onNext;

  final VoidCallback onRemove;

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
                child: TweenAnimationBuilder(
                  tween: Tween<double>(end: row.done ? 1 : 0),
                  duration: motion.reduced ? Duration.zero : _NoteSheetState._strike,
                  curve: Curves.easeInOut,
                  builder: (context, struck, _) {
                    // The field is built again each time, and draws them.
                    row.text
                      ..struck = struck
                      ..line = c.textMuted;
                    return TextField(
                      controller: row.text,
                      focusNode: row.focus,
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => onChanged(),
                      onSubmitted: (_) => onNext(),
                      contextMenuBuilder: noteTextMenu(row.text, onMakeTask),
                      style: LoopdType.body.copyWith(
                        color: Color.lerp(c.textPrimary, c.textMuted, struck),
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                      cursorColor: look.accent,
                      decoration: InputDecoration.collapsed(
                        hintText: 'List item',
                        hintStyle: LoopdType.body.copyWith(
                          color: c.textMuted,
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            // Remove shows on the row being typed in. It counts as part of
            // the field, so tapping it does not close the keyboard first and
            // take the button away mid-tap.
            ListenableBuilder(
              listenable: row.focus,
              builder: (context, _) => row.focus.hasFocus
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
    required this.accent,
    required this.name,
    required this.chosen,
    required this.ring,
    required this.onTap,
    this.rainbow = false,
    super.key,
  });

  /// Null for the rainbow while none was picked from it.
  final Color? accent;
  final String name;
  final bool chosen;

  /// The gap between the dot and its ring: the sheet's own colour.
  final Color ring;
  final VoidCallback onTap;

  /// Opens the wheel. The colour picked from it is in its middle.
  final bool rainbow;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: LoopdPressable(
      onTap: onTap,
      label: name,
      selected: chosen,
      pressedScale: 0.9,
      child: SizedBox(
        width: 34,
        height: 40,
        child: Center(
          child: AnimatedContainer(
            duration: LoopdMotion.of(context).quick,
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rainbow ? null : accent,
              gradient: rainbow ? noteRainbow : null,
              shape: BoxShape.circle,
              boxShadow: chosen
                  // The accent ring first, then the gap over it.
                  ? [BoxShadow(color: accent!, spreadRadius: 4), BoxShadow(color: ring, spreadRadius: 2)]
                  : null,
            ),
            child: rainbow && accent != null
                ? Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: ring, width: 1.5),
                    ),
                  )
                : null,
          ),
        ),
      ),
    ),
  );
}
