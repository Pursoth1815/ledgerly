import 'dart:math';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';
import 'planner_dao.dart';
import 'planner_types.dart';

part 'notes_engine.g.dart';

/// Saves, changes and lists notes (proposal section 8, mockups 8 and 8b).
/// The only writer of the notes tables. The note sheet saves as you type,
/// and the capture sheet and text shared into Loopd add notes through it
/// later (Phase 7, part 4).
///
/// Notes are listed pinned first, then by when they were last edited
/// (proposal section 8). Pinning is not an edit, so it keeps a note's place
/// among the pinned or the others.
class NotesEngine {
  NotesEngine(AppDatabase db, {DateTime Function()? clock, Random? random})
    : _dao = PlannerDao(db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final PlannerDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Every note, in the order the Planner lists them, as they change.
  Stream<List<Note>> watchNotes() => _dao.watchChanges().asyncMap((_) => notes());

  /// Every note, in the order the Planner lists them.
  Future<List<Note>> notes() async {
    final items = <String, List<NoteItem>>{};
    for (final row in await _dao.allItems()) {
      (items[row.noteId] ??= []).add(NoteItem(row.itemText, done: row.done));
    }
    final notes = [for (final row in await _dao.allNotes()) _note(row, items[row.id] ?? const [])]
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        final edited = b.updatedAt.compareTo(a.updatedAt);
        return edited != 0 ? edited : b.createdAt.compareTo(a.createdAt);
      });
    return notes;
  }

  Future<Note?> note(String id) async {
    final row = await _dao.noteById(id);
    if (row == null) return null;
    final items = [for (final item in await _dao.itemsOf(id)) NoteItem(item.itemText, done: item.done)];
    return _note(row, items);
  }

  /// Saves a new note and returns its id. An empty one is refused.
  Future<String> add(NoteInput input) async {
    if (input.isEmpty) throw const PlannerException(PlannerFailure.emptyNote);
    final id = _newId();
    final now = _now;
    await _dao.put(_row(input, id: id, createdAt: now, updatedAt: now), _items(id, input), isNew: true);
    return id;
  }

  /// Changes note [id]. An empty one is refused: delete it instead.
  ///
  /// Ticking or unticking checklist rows is not an edit, as pinning is not:
  /// the note keeps its place in the Planner (owner, 12 Dec 2026).
  Future<void> edit(String id, NoteInput input) async {
    if (input.isEmpty) throw const PlannerException(PlannerFailure.emptyNote);
    final existing = await _dao.noteById(id);
    if (existing == null) throw const PlannerException(PlannerFailure.notFound);
    final before = await note(id);
    final onlyTicks = before != null && _sameButTicks(before.input, input);
    await _dao.put(
      _row(input, id: id, createdAt: existing.createdAt, updatedAt: onlyTicks ? existing.updatedAt : _now),
      _items(id, input),
      isNew: false,
    );
  }

  /// Whether [after] differs from [before] only in which rows are ticked,
  /// and so in their order.
  static bool _sameButTicks(NoteInput before, NoteInput after) {
    if (before.kind != NoteKind.checklist || after.kind != NoteKind.checklist) return false;
    if (before.title.trim() != after.title.trim() || before.colour != after.colour || before.pinned != after.pinned) {
      return false;
    }
    // In any order: a ticked row moves to the bottom (owner, 12 Dec 2026).
    List<String> rows(NoteInput input) => [
      for (final item in input.items)
        if (item.text.trim().isNotEmpty) item.text.trim(),
    ]..sort();
    final a = rows(before);
    final b = rows(after);
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Pins or unpins note [id]; its last edit stays as it was.
  Future<void> setPinned(String id, {required bool pinned}) async {
    if (await _dao.setPinned(id, pinned: pinned) == 0) throw const PlannerException(PlannerFailure.notFound);
  }

  /// Deletes note [id] and returns it, so Undo can put it back.
  Future<Note> delete(String id) async {
    final existing = await note(id);
    if (existing == null) throw const PlannerException(PlannerFailure.notFound);
    await _dao.remove(id);
    return existing;
  }

  /// Puts back a note that [delete] removed, in its old place.
  Future<void> restore(Note note) async {
    if (await _dao.noteById(note.id) != null) return;
    await _dao.put(
      _row(
        note.input,
        id: note.id,
        createdAt: note.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAt: note.updatedAt.toUtc().millisecondsSinceEpoch,
      ),
      _items(note.id, note.input),
      isNew: true,
    );
  }

  /// A checklist keeps its rows with words, and no body; a text note keeps
  /// its words, and no rows. The title is trimmed.
  static NotesCompanion _row(NoteInput input, {required String id, required int createdAt, required int updatedAt}) =>
      NotesCompanion(
        id: Value(id),
        title: Value(input.title.trim()),
        kind: Value(input.kind.db),
        body: Value(input.kind == NoteKind.text ? input.body : ''),
        colour: Value(input.colour.db),
        pinned: Value(input.pinned),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
      );

  static List<NoteItemsCompanion> _items(String id, NoteInput input) {
    if (input.kind != NoteKind.checklist) return const [];
    final kept = input.items.where((item) => item.text.trim().isNotEmpty).toList();
    return [
      for (final (position, item) in kept.indexed)
        NoteItemsCompanion(
          noteId: Value(id),
          position: Value(position),
          itemText: Value(item.text.trim()),
          done: Value(item.done),
        ),
    ];
  }

  static Note _note(NoteRow row, List<NoteItem> items) => Note(
    id: row.id,
    title: row.title,
    kind: NoteKind.fromDb(row.kind),
    body: row.body,
    items: items,
    colour: NoteColour.fromDb(row.colour),
    pinned: row.pinned,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true).toLocal(),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true).toLocal(),
  );
}

@Riverpod(keepAlive: true)
NotesEngine notesEngine(Ref ref) => NotesEngine(ref.watch(appDatabaseProvider));
